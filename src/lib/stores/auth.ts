import { writable } from 'svelte/store';
import { supabase } from '../supabase';
import type { User } from '@supabase/supabase-js';

interface Profile {
  id: string;
  email: string;
  full_name: string;
  role: 'admin' | 'toko' | 'pelanggan';
  phone: string | null;
}

interface AuthState {
  user: User | null;
  profile: Profile | null;
  loading: boolean;
}

function createAuthStore() {
  const { subscribe, set, update } = writable<AuthState>({
    user: null,
    profile: null,
    loading: true,
  });

  return {
    subscribe,
    initialize: async () => {
      const { data: { session } } = await supabase.auth.getSession();

      if (session?.user) {
        const { data: profile } = await supabase
          .from('profiles')
          .select('*')
          .eq('id', session.user.id)
          .maybeSingle();

        set({
          user: session.user,
          profile: profile,
          loading: false,
        });
      } else {
        set({ user: null, profile: null, loading: false });
      }

      supabase.auth.onAuthStateChange((_event, session) => {
        (async () => {
          if (session?.user) {
            const { data: profile } = await supabase
              .from('profiles')
              .select('*')
              .eq('id', session.user.id)
              .maybeSingle();

            set({
              user: session.user,
              profile: profile,
              loading: false,
            });
          } else {
            set({ user: null, profile: null, loading: false });
          }
        })();
      });
    },
    signUp: async (email: string, password: string, fullName: string, role: 'toko' | 'pelanggan' = 'pelanggan') => {
      const { data, error } = await supabase.auth.signUp({
        email,
        password,
        options: {
          data: {
            full_name: fullName,
            role: role,
          },
        },
      });

      return { data, error };
    },
    signIn: async (email: string, password: string) => {
      const { data, error } = await supabase.auth.signInWithPassword({
        email,
        password,
      });

      return { data, error };
    },
    signOut: async () => {
      const { error } = await supabase.auth.signOut();
      if (!error) {
        set({ user: null, profile: null, loading: false });
      }
      return { error };
    },
    signInWithGoogle: async () => {
      const { data, error } = await supabase.auth.signInWithOAuth({
        provider: 'google',
        options: {
          redirectTo: window.location.origin,
        },
      });

      return { data, error };
    },
    upgradeToToko: async () => {
      const session = await supabase.auth.getSession();
      if (!session.data.session?.user) {
        return { error: new Error('No user logged in') };
      }

      const { error } = await supabase
        .from('profiles')
        .update({ role: 'toko' })
        .eq('id', session.data.session.user.id);

      if (!error) {
        // Refresh profile data
        const { data: profile } = await supabase
          .from('profiles')
          .select('*')
          .eq('id', session.data.session.user.id)
          .maybeSingle();

        update((state) => ({
          ...state,
          profile: profile,
        }));
      }

      return { error };
    },
  };
}

export const authStore = createAuthStore();
