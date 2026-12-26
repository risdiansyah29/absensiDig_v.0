import React, { useEffect, useRef } from 'react';
import { animate, useReducedMotion } from 'motion/react';
import { EASE_SMOOTH } from '../../lib/motion';

function toSafeNumber(value) {
  const num = Number(value);
  return Number.isFinite(num) ? num : 0;
}

function formatNumber(num, decimals, prefix, suffix) {
  const formatted =
    decimals > 0 ? num.toFixed(decimals) : String(Math.round(num) || 0);
  return `${prefix}${formatted}${suffix}`;
}

export default function AnimatedNumber({
  value,
  decimals = 0,
  prefix = '',
  suffix = '',
  className = ''
}) {
  const target = toSafeNumber(value);
  const prefersReducedMotion = useReducedMotion();
  const nodeRef = useRef(null);
  const initialTextRef = useRef(formatNumber(target, decimals, prefix, suffix));
  const prevTargetRef = useRef(target);
  const currentValueRef = useRef(target);

  useEffect(() => {
    const node = nodeRef.current;
    if (!node) return undefined;

    const from = currentValueRef.current;
    const targetChanged = prevTargetRef.current !== target;
    prevTargetRef.current = target;

    if (prefersReducedMotion || !targetChanged || from === target) {
      currentValueRef.current = target;
      node.textContent = formatNumber(target, decimals, prefix, suffix);
      return undefined;
    }

    const controls = animate(from, target, {
      duration: 0.35,
      ease: EASE_SMOOTH,
      onUpdate: (latest) => {
        currentValueRef.current = latest;
        if (nodeRef.current) {
          nodeRef.current.textContent = formatNumber(latest, decimals, prefix, suffix);
        }
      },
      onComplete: () => {
        currentValueRef.current = target;
        if (nodeRef.current) {
          nodeRef.current.textContent = formatNumber(target, decimals, prefix, suffix);
        }
      }
    });

    return () => {
      controls.stop();
    };
  }, [target, decimals, prefix, suffix, prefersReducedMotion]);

  return (
    <span ref={nodeRef} className={className}>
      {initialTextRef.current}
    </span>
  );
}
