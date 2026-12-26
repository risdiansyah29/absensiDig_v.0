import React, { useMemo, useState, useRef } from 'react';
import { AnimatePresence, LayoutGroup, m } from 'motion/react';
import {
  LayoutDashboard,
  ClipboardCheck,
  FileBarChart,
  User,
  Home,
  CalendarCheck,
  MessageCircle,
  FileSpreadsheet,
  CalendarRange,
  GraduationCap,
  Clock,
  History,
  LogOut,
  X,
  CalendarDays
} from 'lucide-react';
import { useSchool } from '../context/SchoolContext';
import { getInitials } from '../utils/formatters';
import { AnimatedDrawer } from './motion';
import { EASE_SMOOTH, SPRING_NAV, SPRING_SNAPPY, tapScaleNav } from '../lib/motion';

/**
 * Bottom Navigation Bar khusus tampilan smartphone (< 768px / `md:hidden`).
 * Menampilkan 4 ikon utama dinamis sesuai peran pengguna dengan badge notifikasi
 * dan bottom-sheet cepat untuk navigasi sekunder / profil.
 */
export default function MobileBottomNav() {
  const {
    profile,
    currentRole,
    students,
    dailyRecordsByStudentId,
    linkedChildren,
    activeModule,
    setActiveModule,
    handleLogout
  } = useSchool();

  const [openSheet, setOpenSheet] = useState(null); // null | 'absensi' | 'profil'
  const lastSheetRef = useRef('profil');
  if (openSheet) {
    lastSheetRef.current = openSheet;
  }
  const renderedSheet = openSheet || lastSheetRef.current;

  const isParent = Boolean(currentRole?.isParentPortal);
  const isUks = profile?.role === 'uks';

  // Jumlah siswa belum diabsen hari ini (untuk badge menu Absensi)
  const unrecordedCount = useMemo(() => {
    if (isParent || isUks || !Array.isArray(students) || students.length === 0) return 0;
    const recordedMap = dailyRecordsByStudentId || {};
    let pending = 0;
    for (const s of students) {
      if (!recordedMap[s.id]) pending += 1;
    }
    return pending;
  }, [isParent, isUks, students, dailyRecordsByStudentId]);

  const parentNotesCount = useMemo(() => {
    if (!isParent || !Array.isArray(linkedChildren)) return 0;
    return linkedChildren.filter((c) => Boolean(c.medical_notes)).length;
  }, [isParent, linkedChildren]);

  const navItems = useMemo(() => {
    if (isParent) {
      return [
        {
          id: 'home',
          label: 'Beranda',
          Icon: Home,
          active: activeModule === 'parent_portal' && !openSheet,
          badge: 0,
          onClick: () => {
            setOpenSheet(null);
            setActiveModule('parent_portal');
            window.scrollTo({ top: 0, behavior: 'smooth' });
          }
        },
        {
          id: 'raport',
          label: 'Raport',
          Icon: FileBarChart,
          active: activeModule === 'rapor_report' && !openSheet,
          badge: 0,
          onClick: () => {
            setOpenSheet(null);
            setActiveModule('rapor_report');
          }
        },
        {
          id: 'notes',
          label: 'Catatan',
          Icon: MessageCircle,
          active: false,
          badge: parentNotesCount,
          onClick: () => {
            setOpenSheet(null);
            setActiveModule('parent_portal');
            window.scrollTo({ top: document.body.scrollHeight, behavior: 'smooth' });
          }
        },
        {
          id: 'profil',
          label: 'Profil',
          Icon: User,
          active: openSheet === 'profil',
          badge: 0,
          onClick: () => setOpenSheet((prev) => (prev === 'profil' ? null : 'profil'))
        }
      ];
    }

    const homeModule = isUks ? 'rapor_report' : currentRole.canAccessMonthly ? 'rekap_bulanan' : 'absensi_harian';

    return [
      {
        id: 'beranda',
        label: 'Beranda',
        Icon: LayoutDashboard,
        active: activeModule === homeModule && !openSheet,
        badge: 0,
        onClick: () => {
          setOpenSheet(null);
          setActiveModule(homeModule);
        }
      },
      {
        id: 'absensi',
        label: 'Absensi',
        Icon: ClipboardCheck,
        active:
          openSheet === 'absensi' ||
          (!openSheet &&
            (activeModule === 'absensi_harian' || activeModule.startsWith('export_csv'))),
        badge: unrecordedCount,
        onClick: () => {
          if (currentRole.canExportImportCsv) {
            setOpenSheet((prev) => (prev === 'absensi' ? null : 'absensi'));
          } else if (currentRole.canAccessAttendance) {
            setOpenSheet(null);
            setActiveModule('absensi_harian');
          } else {
            setOpenSheet(null);
            setActiveModule('rapor_report');
          }
        }
      },
      {
        id: 'raport',
        label: 'Raport',
        Icon: FileBarChart,
        active:
          ((activeModule === 'rapor_report' && homeModule !== 'rapor_report') ||
            activeModule === 'weekly_report') &&
          !openSheet,
        badge: 0,
        onClick: () => {
          setOpenSheet(null);
          setActiveModule(currentRole.canAccessRaport ? 'rapor_report' : 'weekly_report');
        }
      },
      {
        id: 'profil',
        label: 'Profil',
        Icon: User,
        active:
          openSheet === 'profil' ||
          (!openSheet && ['teachers', 'schedule_settings', 'audit_log'].includes(activeModule)),
        badge: 0,
        onClick: () => setOpenSheet((prev) => (prev === 'profil' ? null : 'profil'))
      }
    ];
  }, [
    isParent,
    isUks,
    currentRole,
    activeModule,
    openSheet,
    unrecordedCount,
    parentNotesCount,
    setActiveModule
  ]);

  const navigateAndClose = (moduleId) => {
    setActiveModule(moduleId);
    setOpenSheet(null);
  };

  const displayName = profile?.full_name || 'Pengguna Sekolah Binekas';

  return (
    <>
      {/* Bottom Sheet Cepat (Absensi / Profil & Pengaturan) */}
      <AnimatedDrawer
        isOpen={Boolean(openSheet)}
        onClose={() => setOpenSheet(null)}
        side="bottom"
        wrapperClassName="md:hidden z-40"
        panelClassName="w-full bg-white rounded-t-3xl border-t border-slate-100 shadow-2xl px-5 pt-4 pb-24 space-y-4"
        ariaLabel={renderedSheet === 'absensi' ? 'Menu cepat absensi' : 'Profil dan pengaturan'}
      >
            <div className="flex items-center justify-between">
              <h2 className="font-display text-base font-extrabold text-[#1E293B]">
                {renderedSheet === 'absensi' ? 'Menu Absensi & Ekspor' : 'Profil & Pengaturan'}
              </h2>
              <button
                type="button"
                onClick={() => setOpenSheet(null)}
                aria-label="Tutup menu"
                className="p-2 rounded-xl text-slate-500 hover:bg-slate-100 cursor-pointer"
              >
                <X className="w-4 h-4" aria-hidden="true" />
              </button>
            </div>

            {renderedSheet === 'absensi' ? (
              <div className="space-y-2">
                {currentRole.canAccessAttendance && (
                  <button
                    type="button"
                    onClick={() => navigateAndClose('absensi_harian')}
                    className="w-full flex items-center justify-between px-4 py-3 rounded-2xl border border-slate-200 bg-[#F8FAFC] text-left text-sm font-bold text-[#1E293B] active:scale-[0.99] transition cursor-pointer"
                  >
                    <span className="flex items-center gap-3">
                      <ClipboardCheck className="w-5 h-5 text-[#0099A8]" aria-hidden="true" />
                      <span>Input Kehadiran Harian</span>
                    </span>
                    {unrecordedCount > 0 && (
                      <span className="px-2 py-0.5 rounded-full text-xs font-bold bg-[#E31E24] text-white">
                        {unrecordedCount}
                      </span>
                    )}
                  </button>
                )}
                {currentRole.canExportImportCsv && (
                  <button
                    type="button"
                    onClick={() => navigateAndClose('export_csv')}
                    className="w-full flex items-center gap-3 px-4 py-3 rounded-2xl border border-slate-200 bg-[#F8FAFC] text-left text-sm font-bold text-[#1E293B] active:scale-[0.99] transition cursor-pointer"
                  >
                    <FileSpreadsheet className="w-5 h-5 text-[#15803D]" aria-hidden="true" />
                    <span>Export CSV &amp; Impor</span>
                  </button>
                )}
              </div>
            ) : (
              <div className="space-y-3">
                <div className="flex items-center gap-3 p-3.5 rounded-2xl bg-[#F8FAFC] border border-slate-200">
                  <div className="w-11 h-11 rounded-full bg-[#0099A8]/15 text-[#006F7A] font-bold text-sm flex items-center justify-center shrink-0">
                    {getInitials(displayName)}
                  </div>
                  <div className="min-w-0 flex-1">
                    <p className="text-sm font-bold text-slate-900 truncate">{displayName}</p>
                    <p className="text-xs text-slate-500 truncate">
                      {currentRole.label} • {profile?.unit || profile?.email || '-'}
                    </p>
                  </div>
                </div>

                <div className="grid grid-cols-1 gap-2">
                  <button
                    type="button"
                    onClick={() => navigateAndClose('academic_calendar')}
                    className="w-full flex items-center gap-3 px-4 py-3 rounded-2xl border border-slate-200 bg-white text-left text-sm font-bold text-slate-800 cursor-pointer"
                  >
                    <CalendarDays className="w-4 h-4 text-[#0099A8]" aria-hidden="true" />
                    <span>Kalender Akademik</span>
                  </button>
                  {!isParent && !isUks && (
                    <>
                      {currentRole.canAccessWeekly && (
                        <button
                          type="button"
                          onClick={() => navigateAndClose('weekly_report')}
                          className="w-full flex items-center gap-3 px-4 py-3 rounded-2xl border border-slate-200 bg-white text-left text-sm font-bold text-slate-800 cursor-pointer"
                        >
                          <CalendarRange className="w-4 h-4 text-[#0099A8]" aria-hidden="true" />
                          <span>Laporan Mingguan</span>
                        </button>
                      )}
                      {currentRole.canExportImportCsv && (
                        <button
                          type="button"
                          onClick={() => navigateAndClose('export_csv')}
                          className="w-full flex items-center gap-3 px-4 py-3 rounded-2xl border border-slate-200 bg-white text-left text-sm font-bold text-slate-800 cursor-pointer"
                        >
                          <FileSpreadsheet className="w-4 h-4 text-[#15803D]" aria-hidden="true" />
                          <span>Export CSV &amp; Impor</span>
                        </button>
                      )}
                      {currentRole.canManageUsers && (
                        <button
                          type="button"
                          onClick={() => navigateAndClose('teachers')}
                          className="w-full flex items-center gap-3 px-4 py-3 rounded-2xl border border-slate-200 bg-white text-left text-sm font-bold text-slate-800 cursor-pointer"
                        >
                          <GraduationCap className="w-4 h-4 text-[#0099A8]" aria-hidden="true" />
                          <span>Manajemen Akun &amp; Guru</span>
                        </button>
                      )}
                      {currentRole.canManageSchedule && (
                        <button
                          type="button"
                          onClick={() => navigateAndClose('schedule_settings')}
                          className="w-full flex items-center gap-3 px-4 py-3 rounded-2xl border border-slate-200 bg-white text-left text-sm font-bold text-slate-800 cursor-pointer"
                        >
                          <Clock className="w-4 h-4 text-[#0099A8]" aria-hidden="true" />
                          <span>Jam Masuk &amp; Pulang</span>
                        </button>
                      )}
                      {currentRole.canViewAuditLogs && (
                        <button
                          type="button"
                          onClick={() => navigateAndClose('audit_log')}
                          className="w-full flex items-center gap-3 px-4 py-3 rounded-2xl border border-slate-200 bg-white text-left text-sm font-bold text-slate-800 cursor-pointer"
                        >
                          <History className="w-4 h-4 text-[#0099A8]" aria-hidden="true" />
                          <span>Audit Log &amp; Peran</span>
                        </button>
                      )}
                    </>
                  )}
                </div>

                <button
                  type="button"
                  onClick={() => {
                    setOpenSheet(null);
                    handleLogout();
                  }}
                  className="w-full flex items-center justify-center gap-2 px-4 py-3 rounded-2xl bg-[#E31E24]/10 text-[#B91C1C] border border-[#E31E24]/25 text-sm font-bold active:scale-[0.99] transition cursor-pointer"
                >
                  <LogOut className="w-4 h-4" aria-hidden="true" />
                  <span>Keluar dari Akun</span>
                </button>
              </div>
            )}
      </AnimatedDrawer>

      {/* Bottom Navigation Bar (Smartphone < 768px) */}
      <nav
        aria-label="Navigasi bawah mobile"
        className="no-print md:hidden fixed bottom-0 inset-x-0 z-50 bg-white rounded-t-3xl border-t border-slate-100 shadow-[0_-4px_20px_rgba(0,0,0,0.06)] pb-[env(safe-area-inset-bottom)]"
      >
        <LayoutGroup id="mobile-bottom-nav">
          <div className="h-16 px-4 flex items-center justify-around">
            {navItems.map((item) => {
              const Icon = item.Icon;
              return (
                <m.button
                  key={item.id}
                  type="button"
                  data-motion-button="true"
                  whileTap={tapScaleNav}
                  onClick={item.onClick}
                  aria-label={item.label}
                  aria-current={item.active ? 'page' : undefined}
                  className={`relative flex flex-col items-center justify-center min-w-[56px] min-h-[44px] py-1 px-2 rounded-2xl transition-colors cursor-pointer focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#0099A8] ${
                    item.active ? 'text-[#0099A8]' : 'text-slate-400 hover:text-slate-600'
                  }`}
                >
                  <m.span
                    animate={{ scale: item.active ? 1.1 : 1, y: item.active ? -1 : 0 }}
                    transition={SPRING_SNAPPY}
                    className="relative inline-flex items-center justify-center"
                  >
                    <Icon className="w-6 h-6" strokeWidth={item.active ? 2.4 : 1.9} aria-hidden="true" />
                    <AnimatePresence>
                      {item.badge > 0 && (
                        <m.span
                          key="badge"
                          initial={{ scale: 0.6, opacity: 0 }}
                          animate={{ scale: 1, opacity: 1 }}
                          exit={{ scale: 0.6, opacity: 0 }}
                          transition={{ duration: 0.16, ease: EASE_SMOOTH }}
                          className="bg-[#E31E24] text-white text-[10px] font-bold min-w-[18px] h-[18px] px-1 rounded-full flex items-center justify-center absolute -top-1.5 -right-2 tabular-nums shadow-xs"
                        >
                          {item.badge > 99 ? '99+' : item.badge}
                        </m.span>
                      )}
                    </AnimatePresence>
                  </m.span>
                  <span className="mt-1 h-1.5 flex items-center justify-center" aria-hidden="true">
                    {item.active && (
                      <m.span
                        layoutId="active-mobile-tab"
                        transition={SPRING_NAV}
                        className="w-1.5 h-1.5 rounded-full bg-[#0099A8]"
                      />
                    )}
                  </span>
                </m.button>
              );
            })}
          </div>
        </LayoutGroup>
      </nav>
    </>
  );
}
