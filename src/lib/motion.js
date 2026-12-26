// GPU-only motion tokens & reusable variants (transform & opacity exclusively).

export const EASE_SMOOTH = [0.22, 1, 0.36, 1];
export const EASE_EXIT = [0.4, 0, 1, 1];

export const SPRING_SNAPPY = {
  type: 'spring',
  stiffness: 420,
  damping: 32,
  mass: 0.8
};

export const SPRING_SOFT = {
  type: 'spring',
  stiffness: 280,
  damping: 28,
  mass: 0.9
};

export const SPRING_NAV = {
  type: 'spring',
  stiffness: 380,
  damping: 30,
  mass: 0.8
};

export const DURATION_MICRO = 0.16;
export const DURATION_TRANSITION = 0.22;
export const DURATION_EXIT = 0.14;

export const VIEWPORT_ONCE = {
  once: true,
  amount: 0.15
};

export const tapScale = { scale: 0.95 };
export const tapScaleSubtle = { scale: 0.985 };
export const tapScaleNav = { scale: 0.92 };

export const buttonHover = {
  y: -1.5,
  transition: { duration: DURATION_MICRO, ease: EASE_SMOOTH }
};

export const buttonTap = {
  scale: 0.955,
  transition: { duration: 0.1, ease: EASE_EXIT }
};

export const tabContentVariants = {
  initial: { opacity: 0, y: 6 },
  animate: {
    opacity: 1,
    y: 0,
    transition: { duration: 0.18, ease: EASE_SMOOTH }
  },
  exit: {
    opacity: 0,
    y: -4,
    transition: { duration: 0.12, ease: EASE_EXIT }
  }
};

export const cardHover = {
  y: -2,
  transition: { duration: DURATION_MICRO, ease: EASE_SMOOTH }
};

export const fadeInUp = {
  hidden: { opacity: 0, y: 8 },
  visible: {
    opacity: 1,
    y: 0,
    transition: { duration: DURATION_TRANSITION, ease: EASE_SMOOTH }
  },
  exit: {
    opacity: 0,
    y: -4,
    transition: { duration: DURATION_EXIT, ease: EASE_EXIT }
  }
};

export const scaleIn = {
  hidden: { opacity: 0, scale: 0.96 },
  visible: {
    opacity: 1,
    scale: 1,
    transition: { duration: DURATION_TRANSITION, ease: EASE_SMOOTH }
  },
  exit: {
    opacity: 0,
    scale: 0.96,
    transition: { duration: DURATION_EXIT, ease: EASE_EXIT }
  }
};

// Use ONLY for small groups (4-8 summary cards), never for large table rows.
export const staggerContainer = {
  hidden: { opacity: 0 },
  visible: {
    opacity: 1,
    transition: {
      staggerChildren: 0.04,
      delayChildren: 0.02
    }
  }
};

export const staggerItem = {
  hidden: { opacity: 0, y: 8 },
  visible: {
    opacity: 1,
    y: 0,
    transition: { duration: 0.2, ease: EASE_SMOOTH }
  }
};

export const modalBackdrop = {
  hidden: { opacity: 0 },
  visible: {
    opacity: 1,
    transition: { duration: DURATION_MICRO, ease: EASE_SMOOTH }
  },
  exit: {
    opacity: 0,
    transition: { duration: 0.12, ease: EASE_EXIT }
  }
};

export const modalPanel = {
  hidden: { opacity: 0, scale: 0.96, y: 8 },
  visible: {
    opacity: 1,
    scale: 1,
    y: 0,
    transition: { duration: 0.2, ease: EASE_SMOOTH }
  },
  exit: {
    opacity: 0,
    scale: 0.97,
    y: 6,
    transition: { duration: 0.12, ease: EASE_EXIT }
  }
};

export const drawerPanelLeft = {
  hidden: { x: '-100%' },
  visible: {
    x: 0,
    transition: { duration: 0.24, ease: EASE_SMOOTH }
  },
  exit: {
    x: '-100%',
    transition: { duration: 0.18, ease: EASE_EXIT }
  }
};

export const drawerPanelBottom = {
  hidden: { y: '100%' },
  visible: {
    y: 0,
    transition: { duration: 0.24, ease: EASE_SMOOTH }
  },
  exit: {
    y: '100%',
    transition: { duration: 0.18, ease: EASE_EXIT }
  }
};

export const toastItem = {
  hidden: { opacity: 0, x: 18, scale: 0.96 },
  visible: {
    opacity: 1,
    x: 0,
    scale: 1,
    transition: SPRING_SNAPPY
  },
  exit: {
    opacity: 0,
    x: 24,
    scale: 0.96,
    transition: { duration: DURATION_EXIT, ease: EASE_EXIT }
  }
};

export const pageVariants = {
  initial: { opacity: 0, y: 8 },
  animate: {
    opacity: 1,
    y: 0,
    transition: { duration: DURATION_TRANSITION, ease: EASE_SMOOTH }
  },
  exit: {
    opacity: 0,
    y: -4,
    transition: { duration: 0.13, ease: EASE_EXIT }
  }
};
