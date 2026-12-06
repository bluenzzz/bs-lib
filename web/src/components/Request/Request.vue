<script setup lang="ts">
import { computed, nextTick, ref } from 'vue'
import { useNuiEvent } from '@/hooks/nuiEvent'

interface RequestItem {
  id: number
  text: string
  time: number
  acceptKey: string
  declineKey: string
  accepted?: boolean
  startedAt: number
}

const MAX_VISIBLE = 3

const requests = ref<RequestItem[]>([])
const visible = computed(() => requests.value.slice(0, MAX_VISIBLE))
const hiddenCount = computed(() => requests.value.length - visible.value.length)

const vTimer = {
  mounted(element: HTMLElement, { value }: { value: RequestItem }) {
    element.style.animationDuration = `${value.time}s`
    element.style.animationDelay = `${value.startedAt - performance.now()}ms`
  },
}

useNuiEvent<Omit<RequestItem, 'startedAt'>>('RequestAdd', (data) => {
  requests.value.push({ ...data, startedAt: performance.now() })
})

useNuiEvent<{ id: number; accepted?: boolean }>('RequestRemove', async ({ id, accepted }) => {
  const request = requests.value.find((item) => item.id === id)
  if (!request) return

  request.accepted = accepted
  await nextTick()
  requests.value = requests.value.filter((item) => item.id !== id)
})
</script>

<template>
  <aside class="requests" aria-live="polite">
    <TransitionGroup name="request" tag="ul" class="requests__list">
      <li
        v-for="(request, index) in visible"
        :key="request.id"
        class="request"
        :class="{
          'request--waiting': index > 0,
          'request--accepted': request.accepted === true,
          'request--declined': request.accepted === false,
        }"
      >
        <p class="request__text">{{ request.text }}</p>

        <div v-if="index === 0" class="request__actions">
          <span class="request__action request__action--accept">
            <kbd>{{ request.acceptKey }}</kbd>
            <svg viewBox="0 0 24 24" role="img" aria-label="Accept"><path d="M5 12.5l4.5 4.5L19 7.5" /></svg>
          </span>
          <span class="request__action request__action--decline">
            <kbd>{{ request.declineKey }}</kbd>
            <svg viewBox="0 0 24 24" role="img" aria-label="Decline"><path d="M6.5 6.5l11 11M17.5 6.5l-11 11" /></svg>
          </span>
        </div>

        <span class="request__timer" v-timer="request"></span>
      </li>
    </TransitionGroup>

    <p v-if="hiddenCount > 0" class="requests__more">+{{ hiddenCount }}</p>
  </aside>
</template>

<style scoped lang="scss">
.requests {
  --primary: rgb(79, 152, 255);
  --success: rgb(111, 208, 140);
  --success-soft: rgba(111, 208, 140, 0.14);
  --danger: rgb(232, 52, 78);
  --danger-soft: rgba(232, 52, 78, 0.18);
  --line: rgba(255, 255, 255, 0.08);
  --backdrop: rgba(12, 13, 16, 0.96);
  --overlay: rgba(12, 13, 16, 0.72);
  --radius: 2.5px;

  position: absolute;
  top: 22vh;
  right: 3.2rem;
  width: min(32rem, 80vw);

  font-family: 'Satoshi', sans-serif;
  color: white;

  &__list {
    position: relative;
    display: flex;
    flex-direction: column;
    gap: 0.8rem;
    list-style: none;
  }

  &__more {
    margin-top: 0.8rem;
    text-align: right;
    font-size: 1.3rem;
    font-weight: 700;
    text-shadow: 0 0 6px rgba(0, 0, 0, 0.7);
  }
}

.request {
  position: relative;
  width: 100%;
  padding: 1.4rem 1.6rem;
  display: flex;
  flex-direction: column;
  gap: 1.2rem;

  background: var(--backdrop);
  border: 1px solid var(--line);
  border-left: 2px solid var(--primary);
  border-radius: var(--radius);
  overflow: hidden;

  &__text {
    font-size: 1.5rem;
    font-weight: 500;
    line-height: 1.4;
    white-space: pre-line;
    overflow-wrap: anywhere;
  }

  &__actions {
    display: flex;
    gap: 0.8rem;
  }

  &__action {
    flex: 1;
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 0.8rem;
    padding: 0.6rem;
    border: 1px solid;
    border-radius: var(--radius);

    kbd {
      padding: 0.1rem 0.7rem;
      font-family: inherit;
      font-size: 1.3rem;
      font-weight: 700;
      color: white;
      background: var(--overlay);
      border-radius: var(--radius);
    }

    svg {
      width: 1.8rem;
      height: 1.8rem;
      fill: none;
      stroke: currentColor;
      stroke-width: 2.5;
      stroke-linecap: round;
      stroke-linejoin: round;
    }

    &--accept {
      color: var(--success);
      background: var(--success-soft);
      border-color: rgba(111, 208, 140, 0.35);
    }

    &--decline {
      color: var(--danger);
      background: var(--danger-soft);
      border-color: rgba(232, 52, 78, 0.4);
    }
  }

  &__timer {
    position: absolute;
    left: 0;
    bottom: 0;
    width: 100%;
    height: 2px;
    background: var(--primary);
    transform-origin: left;
    animation: request-timer linear forwards;
  }

  &--waiting {
    opacity: 0.7;
  }

  &--accepted {
    border-left-color: var(--success);

    .request__timer {
      background: var(--success);
    }
  }

  &--declined {
    border-left-color: var(--danger);

    .request__timer {
      background: var(--danger);
    }
  }
}

.request-enter-active,
.request-leave-active,
.request-move {
  transition:
    opacity 0.2s ease-out,
    transform 0.2s ease-out;
}

.request-enter-from,
.request-leave-to {
  opacity: 0;
  transform: translateX(1.6rem);
}

.request-leave-active {
  position: absolute;
}

@keyframes request-timer {
  to {
    transform: scaleX(0);
  }
}

@media (prefers-reduced-motion: reduce) {
  .request-enter-active,
  .request-leave-active,
  .request-move {
    transition: none;
  }
}
</style>
