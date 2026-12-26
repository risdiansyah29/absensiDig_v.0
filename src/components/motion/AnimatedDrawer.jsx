import React, { useEffect } from 'react';
import { AnimatePresence, m } from 'motion/react';
import { modalBackdrop, drawerPanelLeft, drawerPanelBottom } from '../../lib/motion';

const wrapperVariants = {
  hidden: {},
  visible: {},
  exit: {}
};

export default function AnimatedDrawer({
  isOpen,
  onClose,
  side = 'left',
  closeOnBackdrop = true,
  closeOnEscape = true,
  wrapperClassName = '',
  backdropClassName = '',
  panelClassName = '',
  role = 'dialog',
  ariaLabel,
  ariaLabelledBy,
  children
}) {
  useEffect(() => {
    if (!isOpen) return undefined;

    const prevOverflow = document.body.style.overflow;
    document.body.style.overflow = 'hidden';

    const handleKeyDown = (e) => {
      if (e.key === 'Escape' && closeOnEscape) {
        onClose?.();
      }
    };

    window.addEventListener('keydown', handleKeyDown);
    return () => {
      document.body.style.overflow = prevOverflow;
      window.removeEventListener('keydown', handleKeyDown);
    };
  }, [isOpen, closeOnEscape, onClose]);

  const isBottom = side === 'bottom';
  const panelVariants = isBottom ? drawerPanelBottom : drawerPanelLeft;
  const alignmentClass = isBottom ? 'items-end justify-center' : 'justify-start';

  const handleBackdropClick = () => {
    if (closeOnBackdrop) {
      onClose?.();
    }
  };

  return (
    <AnimatePresence>
      {isOpen && (
        <m.div
          key="animated-drawer"
          variants={wrapperVariants}
          initial="hidden"
          animate="visible"
          exit="exit"
          className={`fixed inset-0 z-50 flex ${alignmentClass} ${wrapperClassName}`}
        >
          <m.div
            variants={modalBackdrop}
            onClick={handleBackdropClick}
            aria-hidden="true"
            className={`absolute inset-0 bg-slate-900/50 ${backdropClassName}`}
          />
          <m.div
            role={role}
            aria-modal="true"
            aria-label={ariaLabel}
            aria-labelledby={ariaLabelledBy}
            variants={panelVariants}
            onClick={(e) => e.stopPropagation()}
            className={`relative z-10 ${panelClassName}`}
          >
            {children}
          </m.div>
        </m.div>
      )}
    </AnimatePresence>
  );
}
