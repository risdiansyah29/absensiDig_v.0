import React, { useEffect } from 'react';
import { AnimatePresence, m } from 'motion/react';
import { modalBackdrop, modalPanel } from '../../lib/motion';

const wrapperVariants = {
  hidden: {},
  visible: {},
  exit: {}
};

export default function AnimatedModal({
  isOpen,
  onClose,
  closeOnBackdrop = true,
  closeOnEscape = true,
  disableClose = false,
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
      if (e.key === 'Escape' && closeOnEscape && !disableClose) {
        onClose?.();
      }
    };

    window.addEventListener('keydown', handleKeyDown);
    return () => {
      document.body.style.overflow = prevOverflow;
      window.removeEventListener('keydown', handleKeyDown);
    };
  }, [isOpen, closeOnEscape, disableClose, onClose]);

  const handleBackdropClick = () => {
    if (closeOnBackdrop && !disableClose) {
      onClose?.();
    }
  };

  return (
    <AnimatePresence>
      {isOpen && (
        <m.div
          key="animated-modal"
          variants={wrapperVariants}
          initial="hidden"
          animate="visible"
          exit="exit"
          className={`fixed inset-0 z-50 flex items-center justify-center p-4 ${wrapperClassName}`}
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
            variants={modalPanel}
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
