import React, {
  forwardRef,
  useImperativeHandle,
  useMemo,
  useRef,
  useState
} from 'react';
import { Turnstile } from '@marsidev/react-turnstile';
import {
  AlertCircle,
  AlertTriangle,
  CheckCircle2,
  Clock,
  Loader2,
  RefreshCw,
  ShieldCheck
} from 'lucide-react';

const STATUS_CONFIG = {
  idle: {
    container: 'border-slate-200 bg-[#F8FAFC]',
    badge:
      'bg-slate-200/75 text-slate-700 dark:bg-slate-700/80 dark:text-slate-200',
    icon: Loader2,
    iconClass: 'animate-spin',
    label: 'Menunggu...'
  },
  verified: {
    container:
      'border-[#0099A8]/50 bg-[#0099A8]/[0.04] dark:border-[#2DD4BF]/45 dark:bg-[#0F2A30]',
    badge:
      'bg-[#0099A8]/15 text-[#006F7A] dark:bg-[#14B8A6]/20 dark:text-[#5EEAD4]',
    icon: CheckCircle2,
    iconClass: '',
    label: 'Terverifikasi'
  },
  error: {
    container:
      'border-[#E31E24]/35 bg-[#E31E24]/[0.04] dark:border-rose-500/45 dark:bg-[#2A1419]',
    badge:
      'bg-[#E31E24]/12 text-[#B91C1C] dark:bg-rose-500/20 dark:text-[#FCA5A5]',
    icon: AlertCircle,
    iconClass: '',
    label: 'Gagal'
  },
  expired: {
    container:
      'border-[#F37021]/45 bg-[#F37021]/[0.05] dark:border-amber-400/45 dark:bg-[#2B1F11]',
    badge:
      'bg-[#F37021]/15 text-[#B54708] dark:bg-amber-500/20 dark:text-[#FDBA74]',
    icon: Clock,
    iconClass: '',
    label: 'Kedaluwarsa'
  }
};

const DEFAULT_MESSAGES = {
  error:
    'Verifikasi keamanan gagal atau diblokir jaringan. Silakan coba lagi.',
  expired: 'Sesi verifikasi kedaluwarsa. Silakan ulangi verifikasi.'
};

const TURNSTILE_SCRIPT_ID = 'cf-turnstile-script';

/**
 * Widget verifikasi manusia Cloudflare Turnstile yang selaras dengan identitas
 * visual Sekolah Binekas (light/dark mode WCAG AA >= 4.5:1, anti-CLS, aksesibel).
 */
const TurnstileWidget = forwardRef(function TurnstileWidget(
  {
    onSuccess,
    onError,
    onExpire,
    status = 'idle',
    errorMessage = '',
    onRetry,
    className = ''
  },
  ref
) {
  const siteKey = import.meta.env.VITE_TURNSTILE_SITE_KEY?.trim() || '';
  const widgetRef = useRef(null);
  const scriptLoadFailedRef = useRef(false);
  const [mountKey, setMountKey] = useState(0);

  const safeReset = () => {
    try {
      widgetRef.current?.reset?.();
    } catch {
      // Abaikan error jika iframe Turnstile belum selesai dimuat.
    }
  };

  useImperativeHandle(
    ref,
    () => ({
      reset: () => {
        if (!scriptLoadFailedRef.current) {
          safeReset();
        }
      }
    }),
    []
  );

  const scriptOptions = useMemo(
    () => ({
      id: TURNSTILE_SCRIPT_ID,
      onError: () => {
        scriptLoadFailedRef.current = true;
        onError?.('script-load-failed');
      }
    }),
    [onError]
  );

  if (!siteKey) {
    return (
      <div
        role="alert"
        className={`rounded-xl border border-[#F37021]/45 bg-[#F37021]/[0.08] dark:border-amber-400/45 dark:bg-[#2B1F11] p-3.5 sm:p-4 flex items-start gap-3 text-xs sm:text-sm text-[#9A3412] dark:text-[#FDBA74] ${className}`}
      >
        <AlertTriangle
          className="w-5 h-5 shrink-0 mt-0.5 text-[#F37021] dark:text-amber-400"
          aria-hidden="true"
        />
        <div className="space-y-1 min-w-0">
          <p className="font-bold leading-snug">
            Verifikasi Keamanan Belum Dikonfigurasi
          </p>
          <p className="text-xs leading-relaxed">
            Kunci situs verifikasi keamanan (Turnstile) belum tersedia pada
            lingkungan aplikasi ini. Hubungi Tim IT Sekolah Binekas untuk
            melengkapi konfigurasi sebelum melanjutkan login.
          </p>
        </div>
      </div>
    );
  }

  const currentStatus = STATUS_CONFIG[status] || STATUS_CONFIG.idle;
  const StatusIcon = currentStatus.icon;
  const showFeedback = status === 'error' || status === 'expired';
  const feedbackText =
    errorMessage ||
    (status === 'error' ? DEFAULT_MESSAGES.error : DEFAULT_MESSAGES.expired);

  const handleRetry = () => {
    onRetry?.();

    if (scriptLoadFailedRef.current) {
      // Hapus tag skrip gagal agar @marsidev/react-turnstile menyuntikkan ulang api.js.
      const existingScript = document.getElementById(TURNSTILE_SCRIPT_ID);
      if (existingScript?.parentNode) {
        existingScript.parentNode.removeChild(existingScript);
      }
      scriptLoadFailedRef.current = false;
      setMountKey((prev) => prev + 1);
      return;
    }

    safeReset();
  };

  return (
    <section
      aria-label="Verifikasi keamanan"
      className={`rounded-xl border transition-colors duration-200 overflow-hidden ${currentStatus.container} ${className}`}
    >
      {/* Header status tenang & ringkas */}
      <div className="px-3 sm:px-3.5 pt-2.5 pb-2 flex items-center justify-between gap-2">
        <div className="inline-flex items-center gap-1.5 min-w-0">
          <ShieldCheck
            className="w-4 h-4 shrink-0 text-[#0099A8] dark:text-[#5EEAD4]"
            aria-hidden="true"
          />
          <span className="text-xs font-bold text-slate-700 truncate">
            Verifikasi Keamanan
          </span>
        </div>

        <div
          role="status"
          aria-live="polite"
          aria-atomic="true"
          className={`inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full text-[11px] font-bold whitespace-nowrap shrink-0 transition-colors duration-200 ${currentStatus.badge}`}
        >
          <StatusIcon
            className={`w-3 h-3 shrink-0 ${currentStatus.iconClass}`}
            aria-hidden="true"
          />
          <span className="sr-only">Status verifikasi keamanan: </span>
          <span>{currentStatus.label}</span>
        </div>
      </div>

      {/* Area reserved iframe Turnstile (theme tetap light; bingkai lembut di mode gelap) */}
      <div className="px-0.5 sm:px-3.5 pb-2.5">
        <div className="min-h-[65px] w-full overflow-hidden flex items-center justify-center rounded-lg bg-[#FFFFFF] border border-slate-200/80 dark:bg-[#E9EEF3] dark:border-slate-500/40 p-0 sm:p-1">
          <Turnstile
            key={mountKey}
            ref={widgetRef}
            siteKey={siteKey}
            options={{
              theme: 'light',
              language: 'id',
              size: 'flexible'
            }}
            scriptOptions={scriptOptions}
            className="w-full flex justify-center"
            onSuccess={(token) => {
              scriptLoadFailedRef.current = false;
              onSuccess?.(token);
            }}
            onError={(code) => {
              onError?.(code);
            }}
            onExpire={() => {
              onExpire?.();
            }}
            onTimeout={() => {
              onExpire?.();
            }}
            onUnsupported={() => {
              onError?.('unsupported');
            }}
          />
        </div>
      </div>

      {/* Pesan error / kedaluwarsa & tombol retry aksesibel */}
      {showFeedback && (
        <div
          role={status === 'error' ? 'alert' : 'status'}
          aria-live="polite"
          className={`px-3 sm:px-3.5 pb-3 pt-1 flex flex-col sm:flex-row sm:items-center justify-between gap-2.5 border-t ${
            status === 'error'
              ? 'border-[#E31E24]/15 dark:border-rose-500/25'
              : 'border-[#F37021]/20 dark:border-amber-400/25'
          }`}
        >
          <p
            className={`text-xs font-medium leading-relaxed ${
              status === 'error'
                ? 'text-[#B91C1C] dark:text-[#FCA5A5]'
                : 'text-[#B54708] dark:text-[#FDBA74]'
            }`}
          >
            {feedbackText}
          </p>

          <button
            type="button"
            onClick={handleRetry}
            className="self-start sm:self-auto shrink-0 inline-flex items-center justify-center gap-1.5 min-h-[36px] px-3 py-1.5 rounded-lg border border-[#CBD5E1] bg-[#FFFFFF] hover:bg-[#F1F5F9] text-xs font-bold text-slate-700 dark:border-[#64748B] dark:bg-[#1E293B] dark:hover:bg-[#334155] transition cursor-pointer focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#0099A8] focus-visible:ring-offset-1 dark:focus-visible:ring-offset-[#111827]"
          >
            <RefreshCw className="w-3.5 h-3.5 shrink-0" aria-hidden="true" />
            <span>Muat ulang verifikasi</span>
          </button>
        </div>
      )}
    </section>
  );
});

export default TurnstileWidget;
