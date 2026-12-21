<script setup lang="ts">
import { ref } from 'vue'
import { useNuiEvent } from '@/hooks/nuiEvent'

interface ProgressShow {
  show: true
  id: number
  label: string
  duration: number
  cancelKey?: string
  cancelLabel: string
  color?: string
}

interface ProgressHide {
  show: false
  id: number
  completed: boolean
}

type ProgressState = 'running' | 'completed' | 'cancelled'

interface ProgressItem extends Omit<ProgressShow, 'show'> {
  state: ProgressState
}

const LEAVE_DELAY = 350

const progress = ref<ProgressItem | null>(null)
let leaveTimer: ReturnType<typeof setTimeout> | undefined

const vFill = {
  mounted(element: HTMLElement, { value }: { value: number }) {
    element.style.animationDuration = `${value}ms`
  },
}

useNuiEvent<ProgressShow | ProgressHide>('Progress', (data) => {
  if (data.show) {
    clearTimeout(leaveTimer)
    progress.value = {
      id: data.id,
      label: data.label,
      duration: data.duration,
      cancelKey: data.cancelKey,
      cancelLabel: data.cancelLabel,
      color: data.color,
      state: 'running',
    }
    return
  }

  const current = progress.value
  if (!current || current.id !== data.id) return

  current.state = data.completed ? 'completed' : 'cancelled'
  leaveTimer = setTimeout(() => {
    if (progress.value?.id === data.id) progress.value = null
  }, LEAVE_DELAY)
})
</script>

<template>
  <Transition name="progress">
    <section
      v-if="progress"
      :key="progress.id"
      class="progress"
      :class="`progress--${progress.state}`"
      :style="progress.color ? { '--primary': progress.color } : undefined"
      role="progressbar"
      :aria-label="progress.label"
      aria-live="polite"
    >
      <header class="progress__header">
        <h2 class="progress__label">{{ progress.label }}</h2>
        <p v-if="progress.cancelKey && progress.state === 'running'" class="progress__hint">
          <kbd>{{ progress.cancelKey }}</kbd
          >{{ progress.cancelLabel }}
        </p>
      </header>

      <div class="progress__track">
        <div v-fill="progress.duration" class="progress__fill" />
      </div>
    </section>
  </Transition>
</template>

<style scoped lang="scss">
.progress {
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
  bottom: 8vh;
  left: 50%;
  width: min(36rem, 80vw);
  padding: 1.4rem 1.8rem 1.6rem;
  transform: translateX(-50%);

  font-family: 'Satoshi', sans-serif;
  color: white;

  background: var(--backdrop);
  border: 1px solid var(--line);
  border-left: 2px solid var(--accent);
  border-radius: var(--radius);

  &__header {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 1.2rem;
    margin-bottom: 1.2rem;
  }

  &__label {
    font-size: 1.6rem;
    font-weight: 700;
    line-height: 1.3;
    overflow-wrap: anywhere;
  }

  &__hint {
    display: flex;
    flex-shrink: 0;
    align-items: center;
    gap: 0.5rem;
    font-size: 1.1rem;
    font-weight: 500;
    color: var(--muted);

    kbd {
      min-width: 1.6rem;
      padding: 0.1rem 0.4rem;
      font-size: 1rem;
      line-height: 1.4;
      font-family: inherit;
      font-weight: 700;
      text-align: center;
      color: white;
      background: var(--line-strong);
      border-radius: var(--radius);
    }
  }

  &__track {
    height: 0.4rem;
    overflow: hidden;
    background: var(--line-strong);
    border-radius: var(--radius);
  }

  &__fill {
    height: 100%;
    background: var(--accent);
    border-radius: var(--radius);
    transform: scaleX(0);
    transform-origin: left center;
    animation: progress-fill linear forwards;
    transition: background-color 0.15s ease-out;
  }

  &--completed {
    --accent: var(--success);

    .progress__fill {
      animation: none;
      transform: scaleX(1);
    }
  }

  &--cancelled {
    --accent: var(--danger);

    .progress__fill {
      animation-play-state: paused;
    }
  }
}

.progress-enter-active,
.progress-leave-active {
  transition:
    opacity 0.2s ease-out,
    transform 0.2s ease-out;
}

.progress-enter-from,
.progress-leave-to {
  opacity: 0;
  transform: translate(-50%, 1.2rem);
}

@keyframes progress-fill {
  to {
    transform: scaleX(1);
  }
}

@media (prefers-reduced-motion: reduce) {
  .progress-enter-active,
  .progress-leave-active {
    transition: none;
  }
}
</style>
