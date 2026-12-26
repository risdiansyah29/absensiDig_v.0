import React from 'react';
import { m } from 'motion/react';
import { pageVariants } from '../../lib/motion';

export default function PageTransition({ children, className = '', pageKey }) {
  return (
    <m.div
      key={pageKey}
      variants={pageVariants}
      initial="initial"
      animate="animate"
      exit="exit"
      className={className}
    >
      {children}
    </m.div>
  );
}
