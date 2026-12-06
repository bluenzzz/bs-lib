<script setup lang="ts">
import { computed, nextTick, ref } from 'vue'
import { useNuiEvent } from '@/hooks/nuiEvent'

interface RequestItem {
  id: number
  title: string
  text: string
  time: number
  acceptKey: string
  acceptLabel: string
  declineKey: string
  declineLabel: string
  accepted?: boolean
  startedAt: number
}

const MAX_VISIBLE = 3

const requests = ref<RequestItem[]>([])
const visible = computed(() => requests.value.slice(0, MAX_VISIBLE))

const vTimer = {
  mounted(element: SVGElement, { value }: { value: RequestItem }) {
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
        <header class="request__header">
          <h2 class="request__title">{{ request.title }}</h2>
          <svg class="request__timer" viewBox="0 0 20 20" aria-hidden="true">
            <circle cx="10" cy="10" r="8" />
            <circle v-timer="request" class="request__progress" cx="10" cy="10" r="8" pathLength="1" />
          </svg>
        </header>

        <p class="request__text">{{ request.text }}</p>

        <p v-if="index === 0" class="request__hints">
          <span><kbd class="request__key--accept">{{ request.acceptKey }}</kbd>{{ request.acceptLabel }}</span>
          <span><kbd class="request__key--decline">{{ request.declineKey }}</kbd>{{ request.declineLabel }}</span>
        </p>
      </li>
    </TransitionGroup>
  </aside>
</template>

<style scoped lang="scss">
.requests {
  --primary: rgb(79, 152, 255);
  --success: rgb(111, 208, 140);
  --danger: rgb(232, 52, 78);
  --muted: rgba(255, 255, 255, 0.72);
  --line: rgba(255, 255, 255, 0.08);
  --line-strong: rgba(255, 255, 255, 0.16);
  --backdrop: rgba(12, 13, 16, 0.96);
  --radius: 2.5px;
  --accent: var(--primary);

  position: absolute;
  top: 22vh;
  right: 3.2rem;
  width: min(36rem, 80vw);

  font-family: 'Satoshi', sans-serif;
  color: white;

  &__list {
    position: relative;
    display: flex;
    flex-direction: column;
    gap: 0.8rem;
    list-style: none;
  }
}

.request {
  width: 100%;
  padding: 1.6rem 1.8rem;

  background: var(--backdrop);
  border: 1px solid var(--line);
  border-left: 2px solid var(--accent);
  border-radius: var(--radius);

  &__header {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 1.2rem;
  }

  &__title {
    font-size: 1.8rem;
    font-weight: 700;
    line-height: 1.3;
    overflow-wrap: anywhere;
  }

  &__timer {
    flex-shrink: 0;
    width: 2rem;
    height: 2rem;
    transform: rotate(-90deg);

    circle {
      fill: none;
      stroke: var(--line-strong);
      stroke-width: 2.5;
    }

    .request__progress {
      stroke: var(--accent);
      stroke-dasharray: 1;
      animation: request-timer linear forwards;
    }
  }

  &__text {
    margin-top: 0.5rem;
    font-size: 1.6rem;
    font-weight: 500;
    line-height: 1.4;
    color: var(--muted);
    white-space: pre-line;
    overflow-wrap: anywhere;
  }

  &__hints {
    margin-top: 1.4rem;
    display: flex;
    gap: 2rem;
    font-size: 1.4rem;
    font-weight: 500;

    span {
      display: flex;
      align-items: center;
      gap: 0.8rem;
    }

    kbd {
      min-width: 2.4rem;
      padding: 0.2rem 0.6rem;
      font-family: inherit;
      font-weight: 700;
      text-align: center;
      border-radius: var(--radius);
    }

    .request__key--accept {
      color: rgb(12, 13, 16);
      background: var(--success);
    }

    .request__key--decline {
      color: white;
      background: var(--danger);
    }
  }

  &--waiting {
    opacity: 0.7;
  }

  &--accepted {
    --accent: var(--success);
  }

  &--declined {
    --accent: var(--danger);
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
    stroke-dashoffset: 1;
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
