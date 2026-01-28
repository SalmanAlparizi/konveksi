export type Json =
  | string
  | number
  | boolean
  | null
  | { [key: string]: Json | undefined }
  | Json[]

export type OrderStatus = 'pending' | 'accepted' | 'processing' | 'completed' | 'rejected' | 'cancelled'

export interface Database {
  public: {
    Tables: {
      profiles: {
        Row: {
          id: string
          email: string
          full_name: string
          role: 'admin' | 'toko' | 'pelanggan'
          phone: string | null
          created_at: string
          updated_at: string
        }
        Insert: {
          id: string
          email: string
          full_name: string
          role?: 'admin' | 'toko' | 'pelanggan'
          phone?: string | null
          created_at?: string
          updated_at?: string
        }
        Update: {
          id?: string
          email?: string
          full_name?: string
          role?: 'admin' | 'toko' | 'pelanggan'
          phone?: string | null
          created_at?: string
          updated_at?: string
        }
      }
      stores: {
        Row: {
          id: string
          owner_id: string
          name: string
          description: string
          address: string
          phone: string
          logo_url: string | null
          is_active: boolean
          rating_avg: number
          rating_count: number
          orders_completed: number
          created_at: string
          updated_at: string
        }
        Insert: {
          id?: string
          owner_id: string
          name: string
          description?: string
          address?: string
          phone?: string
          logo_url?: string | null
          is_active?: boolean
          rating_avg?: number
          rating_count?: number
          orders_completed?: number
          created_at?: string
          updated_at?: string
        }
        Update: {
          id?: string
          owner_id?: string
          name?: string
          description?: string
          address?: string
          phone?: string
          logo_url?: string | null
          is_active?: boolean
          rating_avg?: number
          rating_count?: number
          orders_completed?: number
          created_at?: string
          updated_at?: string
        }
      }
      products: {
        Row: {
          id: string
          store_id: string
          name: string
          description: string
          price: number
          image_url: string | null
          category: 'kaos' | 'kemeja' | 'jaket' | 'celana' | 'seragam' | 'lainnya'
          is_available: boolean
          created_at: string
          updated_at: string
        }
        Insert: {
          id?: string
          store_id: string
          name: string
          description?: string
          price: number
          image_url?: string | null
          category?: 'kaos' | 'kemeja' | 'jaket' | 'celana' | 'seragam' | 'lainnya'
          is_available?: boolean
          created_at?: string
          updated_at?: string
        }
        Update: {
          id?: string
          store_id?: string
          name?: string
          description?: string
          price?: number
          image_url?: string | null
          category?: 'kaos' | 'kemeja' | 'jaket' | 'celana' | 'seragam' | 'lainnya'
          is_available?: boolean
          created_at?: string
          updated_at?: string
        }
      }
      services: {
        Row: {
          id: string
          store_id: string
          name: string
          description: string
          price_start: number
          estimation_days: number
          min_order: number
          is_active: boolean
          created_at: string
          updated_at: string
        }
        Insert: {
          id?: string
          store_id: string
          name: string
          description?: string
          price_start: number
          estimation_days?: number
          min_order?: number
          is_active?: boolean
          created_at?: string
          updated_at?: string
        }
        Update: {
          id?: string
          store_id?: string
          name?: string
          description?: string
          price_start?: number
          estimation_days?: number
          min_order?: number
          is_active?: boolean
          created_at?: string
          updated_at?: string
        }
      }
      portfolios: {
        Row: {
          id: string
          store_id: string
          title: string
          description: string
          image_url: string
          is_featured: boolean
          created_at: string
          updated_at: string
        }
        Insert: {
          id?: string
          store_id: string
          title: string
          description?: string
          image_url: string
          is_featured?: boolean
          created_at?: string
          updated_at?: string
        }
        Update: {
          id?: string
          store_id?: string
          title?: string
          description?: string
          image_url?: string
          is_featured?: boolean
          created_at?: string
          updated_at?: string
        }
      }
      reviews: {
        Row: {
          id: string
          store_id: string
          user_id: string
          order_id: string | null
          rating: number
          comment: string
          created_at: string
          updated_at: string
        }
        Insert: {
          id?: string
          store_id: string
          user_id: string
          order_id?: string | null
          rating: number
          comment?: string
          created_at?: string
          updated_at?: string
        }
        Update: {
          id?: string
          store_id?: string
          user_id?: string
          order_id?: string | null
          rating?: number
          comment?: string
          created_at?: string
          updated_at?: string
        }
      }
      orders: {
        Row: {
          id: string
          store_id: string
          customer_id: string
          service_id: string | null
          status: OrderStatus
          quantity: number
          notes: string
          deadline: string | null
          total_price: number
          created_at: string
          updated_at: string
        }
        Insert: {
          id?: string
          store_id: string
          customer_id: string
          service_id?: string | null
          status?: OrderStatus
          quantity?: number
          notes?: string
          deadline?: string | null
          total_price?: number
          created_at?: string
          updated_at?: string
        }
        Update: {
          id?: string
          store_id?: string
          customer_id?: string
          service_id?: string | null
          status?: OrderStatus
          quantity?: number
          notes?: string
          deadline?: string | null
          total_price?: number
          created_at?: string
          updated_at?: string
        }
      }
    }
  }
}

// Helper types for easier usage
export type Profile = Database['public']['Tables']['profiles']['Row']
export type Store = Database['public']['Tables']['stores']['Row']
export type Product = Database['public']['Tables']['products']['Row']
export type Service = Database['public']['Tables']['services']['Row']
export type Portfolio = Database['public']['Tables']['portfolios']['Row']
export type Review = Database['public']['Tables']['reviews']['Row']
export type Order = Database['public']['Tables']['orders']['Row']

// Extended types with relations
export interface ReviewWithUser extends Review {
  profiles: Pick<Profile, 'full_name'>
}

export interface OrderWithDetails extends Order {
  services: Pick<Service, 'name'> | null
  profiles: Pick<Profile, 'full_name' | 'phone'>
  stores: Pick<Store, 'name'>
}
