import React, { createContext, useContext, useState, useEffect, useCallback, useMemo, useRef } from 'react';
import {
  supabase,
  isSupabaseConfigured,
  resolvedSupabaseConfigError
} from '../lib/supabaseClient';
import { getRoleConfig } from '../constants/schoolConfig';
import { translateSupabaseError } from '../services/errorTranslator';

const AuthContext = createContext(null);
const TURNSTILE_VERIFY_MODE = (import.meta.env.VITE_TURNSTILE_VERIFY_MODE || 'supabase')
  .trim()
  .toLowerCase();
const CAPTCHA_FAILED_MESSAGE = 'Verifikasi keamanan gagal. Silakan coba lagi.';

export function AuthProvider({ children }) {
  const [session, setSession] = useState(null);
  const [profile, setProfile] = useState(null);
  const [assignedClasses, setAssignedClasses] = useState([]);
  const [linkedChildren, setLinkedChildren] = useState([]);
  const [authLoading, setAuthLoading] = useState(() => isSupabaseConfigured);
  const [authError, setAuthError] = useState('');
  const signingInRef = useRef(false);
  const lastLoadErrorRef = useRef('');

  const loadUserProfile = useCallback(async (currentSession) => {
    if (!supabase || !currentSession?.user) {
      setProfile(null);
      setAssignedClasses([]);
      setLinkedChildren([]);
      setAuthLoading(false);
      lastLoadErrorRef.current = '';
      return null;
    }

    const userId = currentSession.user.id;
    try {
      const { data: profileRow, error: profileErr } = await supabase
        .from('profiles')
        .select('id, full_name, email, phone, role, nip, unit, avatar_url, is_active')
        .eq('id', userId)
        .single();

      if (profileErr || !profileRow) {
        await supabase.auth.signOut();
        setSession(null);
        throw new Error(
          translateSupabaseError(profileErr, 'Profil pengguna tidak ditemukan di database.')
        );
      }

      if (!profileRow.is_active) {
        const inactiveMsg = 'Akun Anda saat ini nonaktif. Hubungi Tim IT Sekolah Binekas.';
        await supabase.auth.signOut();
        setSession(null);
        setProfile(null);
        setAssignedClasses([]);
        setLinkedChildren([]);
        lastLoadErrorRef.current = inactiveMsg;
        setAuthError(inactiveMsg);
        return null;
      }

      let nextAssignedClasses = [];
      let nextLinkedChildren = [];

      if (profileRow.role === 'tim_kelas') {
        const { data: ctRows } = await supabase
          .from('class_teachers')
          .select(
            'id, is_homeroom, classes:class_id (id, code, name, grade_level, phase, school_start_time, school_end_time, academic_year_id)'
          )
          .eq('teacher_id', userId);

        nextAssignedClasses = (ctRows || [])
          .filter((r) => r.classes)
          .map((r) => ({ ...r.classes, is_homeroom: r.is_homeroom }));
      } else if (profileRow.role === 'orang_tua') {
        const { data: spRows } = await supabase
          .from('student_parents')
          .select(
            `
            id, relationship, is_primary_contact, receive_whatsapp,
            students:student_id (
              id, nis, nisn, qr_token, full_name, gender, birth_date, class_id, medical_notes,
              classes:class_id (id, code, name, grade_level, phase, school_start_time, school_end_time)
            )
          `
          )
          .eq('parent_id', userId);

        nextLinkedChildren = (spRows || [])
          .filter((r) => r.students)
          .map((r) => ({
            ...r.students,
            relationship: r.relationship,
            is_primary_contact: r.is_primary_contact,
            receive_whatsapp: r.receive_whatsapp
          }));
      }

      setProfile(profileRow);
      setAssignedClasses(nextAssignedClasses);
      setLinkedChildren(nextLinkedChildren);
      lastLoadErrorRef.current = '';
      setAuthError('');
      return profileRow;
    } catch (err) {
      const msg = err instanceof Error ? err.message : 'Gagal memuat profil akun.';
      setProfile(null);
      setAssignedClasses([]);
      setLinkedChildren([]);
      lastLoadErrorRef.current = msg;
      setAuthError(msg);
      return null;
    } finally {
      setAuthLoading(false);
    }
  }, []);

  useEffect(() => {
    if (!supabase) {
      setAuthLoading(false);
      return undefined;
    }

    let mounted = true;

    supabase.auth
      .getSession()
      .then(({ data: { session: initialSession }, error }) => {
        if (!mounted) return;
        if (error) {
          setAuthError(translateSupabaseError(error));
          setAuthLoading(false);
          return;
        }
        setSession(initialSession || null);
        if (initialSession?.user) {
          loadUserProfile(initialSession);
        } else {
          setAuthLoading(false);
        }
      })
      .catch((err) => {
        if (!mounted) return;
        setAuthError(translateSupabaseError(err));
        setAuthLoading(false);
      });

    const {
      data: { subscription }
    } = supabase.auth.onAuthStateChange((event, nextSession) => {
      if (!mounted) return;
      setSession(nextSession || null);

      if (event === 'SIGNED_OUT' || !nextSession?.user) {
        setProfile(null);
        setAssignedClasses([]);
        setLinkedChildren([]);
        setAuthLoading(false);
        return;
      }

      if (event === 'SIGNED_IN' && signingInRef.current) {
        return;
      }

      if (event === 'SIGNED_IN' || event === 'TOKEN_REFRESHED' || event === 'USER_UPDATED') {
        setTimeout(() => {
          if (mounted) {
            loadUserProfile(nextSession);
          }
        }, 0);
      }
    });

    return () => {
      mounted = false;
      subscription?.unsubscribe();
    };
  }, [loadUserProfile]);

  const signIn = useCallback(
    async ({ email, password, expectedRole = '', captchaToken = '' }) => {
      if (!supabase) {
        const msg = 'Konfigurasi Supabase (.env) belum diisi.';
        setAuthError(msg);
        return { ok: false, error: msg };
      }

      const cleanEmail = String(email || '').trim().toLowerCase();
      if (!cleanEmail || !password) {
        const msg = 'Masukkan email dan kata sandi Anda.';
        setAuthError(msg);
        return { ok: false, error: msg };
      }

      const cleanCaptchaToken = String(captchaToken || '').trim();
      if (!cleanCaptchaToken) {
        setAuthError(CAPTCHA_FAILED_MESSAGE);
        return { ok: false, error: CAPTCHA_FAILED_MESSAGE, resetCaptcha: true };
      }

      setAuthError('');
      lastLoadErrorRef.current = '';
      signingInRef.current = true;
      try {
        let data;
        let error;

        if (TURNSTILE_VERIFY_MODE === 'edge_function') {
          const { data: fnData, error: fnError } = await supabase.functions.invoke(
            'verify-turnstile',
            {
              body: { token: cleanCaptchaToken }
            }
          );

          if (fnError || !fnData?.ok) {
            const msg = fnData?.error || CAPTCHA_FAILED_MESSAGE;
            setAuthError(msg);
            return { ok: false, error: msg, resetCaptcha: true };
          }

          ({ data, error } = await supabase.auth.signInWithPassword({
            email: cleanEmail,
            password
          }));
        } else {
          ({ data, error } = await supabase.auth.signInWithPassword({
            email: cleanEmail,
            password,
            options: {
              captchaToken: cleanCaptchaToken
            }
          }));
        }

        if (error) {
          const friendly = translateSupabaseError(error, 'Email atau kata sandi tidak sesuai.');
          setAuthError(friendly);
          return { ok: false, error: friendly, resetCaptcha: true };
        }

        const loadedProfile = await loadUserProfile(data.session);
        if (!loadedProfile) {
          return {
            ok: false,
            error: lastLoadErrorRef.current || 'Gagal memuat profil akun.',
            resetCaptcha: true
          };
        }

        if (expectedRole && loadedProfile.role !== expectedRole) {
          const expectedLabel = getRoleConfig(expectedRole).label;
          const actualLabel = getRoleConfig(loadedProfile.role).label;
          const mismatchMsg = `Peran tidak sesuai: Akun Anda terdaftar sebagai ${actualLabel}, tidak dapat masuk sebagai ${expectedLabel}. Pilih peran ${actualLabel} untuk melanjutkan.`;
          await supabase.auth.signOut();
          setSession(null);
          setProfile(null);
          setAssignedClasses([]);
          setLinkedChildren([]);
          setAuthError(mismatchMsg);
          return { ok: false, error: mismatchMsg, resetCaptcha: true };
        }

        return { ok: true, session: data.session, profile: loadedProfile };
      } catch (err) {
        const msg = translateSupabaseError(
          err,
          'Gagal menghubungi server autentikasi. Silakan coba lagi.'
        );
        setAuthError(msg);
        return { ok: false, error: msg, resetCaptcha: true };
      } finally {
        signingInRef.current = false;
      }
    },
    [loadUserProfile]
  );

  const signOut = useCallback(async () => {
    if (supabase) {
      await supabase.auth.signOut();
    }
    setSession(null);
    setProfile(null);
    setAssignedClasses([]);
    setLinkedChildren([]);
    setAuthError('');
  }, []);

  const refreshProfile = useCallback(async () => {
    if (session?.user) {
      return loadUserProfile(session);
    }
    return null;
  }, [session, loadUserProfile]);

  const roleConfig = useMemo(() => getRoleConfig(profile?.role), [profile?.role]);

  const value = {
    isConfigured: isSupabaseConfigured,
    configError: resolvedSupabaseConfigError,
    session,
    user: session?.user || null,
    profile,
    roleConfig,
    assignedClasses,
    linkedChildren,
    authLoading,
    authError,
    setAuthError,
    signIn,
    signOut,
    refreshProfile
  };

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export function useAuth() {
  const ctx = useContext(AuthContext);
  if (!ctx) throw new Error('useAuth harus digunakan di dalam AuthProvider');
  return ctx;
}
