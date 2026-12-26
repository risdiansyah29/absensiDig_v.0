import React from 'react';
import { AlertTriangle, Loader2, RefreshCw } from 'lucide-react';
import { AnimatePresence, LazyMotion, MotionConfig, domLayout, m } from 'motion/react';
import { EASE_SMOOTH, EASE_EXIT, DURATION_EXIT, DURATION_TRANSITION } from './lib/motion';
import { ThemeProvider } from './context/ThemeContext';
import { AuthProvider, useAuth } from './context/AuthContext';
import { SchoolProvider, useSchool } from './context/SchoolContext';
import ToastStack from './components/ToastStack';
import AppLayout from './components/AppLayout';
import { PageTransition } from './components/motion';
import LoginPage from './modules/LoginPage';
import AttendanceInputModule from './modules/AttendanceInputModule';
import CsvExportModule from './modules/CsvExportModule';
import MonthlyRecapModule from './modules/MonthlyRecapModule';
import WeeklyReportModule from './modules/WeeklyReportModule';
import RaportModule from './modules/RaportModule';
import AuditLogModule from './modules/AuditLogModule';
import TeacherManagementModule from './modules/TeacherManagementModule';
import ScheduleSettingsModule from './modules/ScheduleSettingsModule';
import ParentPortalModule from './modules/ParentPortalModule';
import AcademicCalendarModule from './modules/AcademicCalendarModule';

class AppErrorBoundary extends React.Component {
  constructor(props) {
    super(props);
    this.state = { hasError: false, error: null };
  }

  static getDerivedStateFromError(error) {
    return { hasError: true, error };
  }

  componentDidCatch(error, info) {
    if (typeof console !== 'undefined' && console.error) {
      console.error('AppErrorBoundary caught error:', error, info);
    }
  }

  handleReload = () => {
    this.setState({ hasError: false, error: null });
    if (typeof this.props.onReset === 'function') {
      this.props.onReset();
    } else if (typeof window !== 'undefined') {
      window.location.reload();
    }
  };

  render() {
    if (this.state.hasError) {
      return (
        <div className="min-h-screen bg-[#F8FAFC] flex items-center justify-center p-6">
          <div
            role="alert"
            className="max-w-md w-full bg-white rounded-2xl border border-slate-200 shadow-lg p-6 sm:p-8 text-center space-y-4"
          >
            <div className="w-12 h-12 rounded-2xl bg-[#E31E24]/10 text-[#B91C1C] border border-[#E31E24]/25 flex items-center justify-center mx-auto">
              <AlertTriangle className="w-6 h-6" aria-hidden="true" />
            </div>
            <div className="space-y-1.5">
              <span className="inline-flex items-center px-2.5 py-0.5 rounded-full text-[11px] font-bold bg-[#0099A8]/10 text-[#006F7A] border border-[#0099A8]/25">
                Portal Kehadiran SD Binekas
              </span>
              <h1 className="font-display text-lg sm:text-xl font-extrabold text-[#1E293B]">
                Terjadi Kendala Saat Memuat Tampilan
              </h1>
              <p className="text-xs sm:text-sm text-slate-600 leading-relaxed">
                Sistem mendeteksi gangguan tak terduga pada halaman ini. Klik tombol di bawah untuk
                memuat ulang tampilan dengan aman.
              </p>
              {this.state.error?.message && (
                <p className="text-[11px] font-mono text-slate-500 bg-[#F8FAFC] border border-slate-200 rounded-xl px-3 py-2 break-words">
                  {this.state.error.message}
                </p>
              )}
            </div>
            <button
              type="button"
              onClick={this.handleReload}
              className="w-full min-h-[42px] inline-flex items-center justify-center gap-2 px-4 py-2.5 rounded-xl bg-[#0099A8] hover:bg-[#007E8B] text-white text-sm font-bold cursor-pointer focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#0099A8]"
            >
              <RefreshCw className="w-4 h-4" aria-hidden="true" />
              <span>Muat Ulang Tampilan</span>
            </button>
          </div>
        </div>
      );
    }
    return this.props.children;
  }
}

function AuthenticatedApp() {
  const { profile, authLoading } = useAuth();
  const { activeModule, currentRole, toasts, dismissToast, addToast } = useSchool();

  const getActiveModuleView = () => {
    if (activeModule === 'academic_calendar') {
      return { pageKey: 'academic_calendar', element: <AcademicCalendarModule /> };
    }

    if (currentRole.isParentPortal) {
      return activeModule === 'rapor_report'
        ? { pageKey: 'parent:rapor_report', element: <RaportModule /> }
        : { pageKey: 'parent:parent_portal', element: <ParentPortalModule /> };
    }

    if (profile.role === 'uks') {
      return { pageKey: 'uks:rapor_report', element: <RaportModule /> };
    }

    switch (activeModule) {
      case 'absensi_harian':
        return { pageKey: 'absensi_harian', element: <AttendanceInputModule /> };
      case 'export_csv':
      case 'export_csv_harian':
        return currentRole.canExportImportCsv
          ? { pageKey: 'export_csv_harian', element: <CsvExportModule key="harian" scope="harian" /> }
          : { pageKey: 'absensi_harian', element: <AttendanceInputModule /> };
      case 'rekap_bulanan':
        return { pageKey: 'rekap_bulanan', element: <MonthlyRecapModule /> };
      case 'export_csv_bulanan':
        return currentRole.canExportImportCsv
          ? { pageKey: 'export_csv_bulanan', element: <CsvExportModule key="bulanan" scope="bulanan" /> }
          : { pageKey: 'rekap_bulanan', element: <MonthlyRecapModule /> };
      case 'weekly_report':
        return { pageKey: 'weekly_report', element: <WeeklyReportModule /> };
      case 'export_csv_mingguan':
        return currentRole.canExportImportCsv
          ? { pageKey: 'export_csv_mingguan', element: <CsvExportModule key="mingguan" scope="mingguan" /> }
          : { pageKey: 'weekly_report', element: <WeeklyReportModule /> };
      case 'rapor_report':
        return currentRole.canAccessRaport
          ? { pageKey: 'rapor_report', element: <RaportModule /> }
          : { pageKey: 'absensi_harian', element: <AttendanceInputModule /> };
      case 'audit_log':
        return currentRole.canViewAuditLogs
          ? { pageKey: 'audit_log', element: <AuditLogModule /> }
          : { pageKey: 'absensi_harian', element: <AttendanceInputModule /> };
      case 'teachers':
        return { pageKey: 'teachers', element: <TeacherManagementModule /> };
      case 'schedule_settings':
        return { pageKey: 'schedule_settings', element: <ScheduleSettingsModule /> };
      case 'parent_portal':
        return { pageKey: 'parent_portal', element: <ParentPortalModule /> };
      default:
        return { pageKey: 'absensi_harian', element: <AttendanceInputModule /> };
    }
  };

  let appView;
  if (authLoading) {
    appView = (
      <PageTransition key="auth-loading" pageKey="auth-loading">
        <div className="min-h-screen bg-[#F8FAFC] flex flex-col items-center justify-center gap-3 p-6 text-slate-600">
          <Loader2 className="w-8 h-8 animate-spin text-[#0099A8]" aria-hidden="true" />
          <p className="text-sm font-semibold">Memuat sesi Portal Kehadiran Sekolah Binekas...</p>
        </div>
      </PageTransition>
    );
  } else if (!profile) {
    appView = (
      <PageTransition key="login-page" pageKey="login-page">
        <LoginPage onNotify={addToast} />
      </PageTransition>
    );
  } else {
    const { pageKey, element } = getActiveModuleView();
    appView = (
      <m.div
        key="authenticated-app"
        initial={{ opacity: 0 }}
        animate={{ opacity: 1, transition: { duration: DURATION_TRANSITION, ease: EASE_SMOOTH } }}
        exit={{ opacity: 0, transition: { duration: DURATION_EXIT, ease: EASE_EXIT } }}
      >
        <AppErrorBoundary onReset={() => window.location.reload()}>
          <AppLayout>
            <AnimatePresence mode="wait">
              <PageTransition key={pageKey} pageKey={pageKey}>
                {element}
              </PageTransition>
            </AnimatePresence>
          </AppLayout>
        </AppErrorBoundary>
      </m.div>
    );
  }

  return (
    <>
      <AnimatePresence mode="wait">{appView}</AnimatePresence>
      {!authLoading && <ToastStack toasts={toasts} onDismiss={dismissToast} />}
    </>
  );
}

export default function App() {
  return (
    <MotionConfig reducedMotion="user">
      <LazyMotion features={domLayout} strict>
        <ThemeProvider>
          <AuthProvider>
            <SchoolProvider>
              <AuthenticatedApp />
            </SchoolProvider>
          </AuthProvider>
        </ThemeProvider>
      </LazyMotion>
    </MotionConfig>
  );
}
