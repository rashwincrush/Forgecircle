export type Json =
  | string
  | number
  | boolean
  | null
  | { [key: string]: Json | undefined }
  | Json[]

export type Database = {
  public: {
    Tables: {
      account_deletion_requests: {
        Row: {
          admin_id: string | null
          completed_at: string | null
          created_at: string | null
          id: string
          initiated_by: string
          reason: string | null
          requested_at: string | null
          status: string
          tenant_id: string
          updated_at: string | null
          user_id: string
        }
        Insert: {
          admin_id?: string | null
          completed_at?: string | null
          created_at?: string | null
          id?: string
          initiated_by?: string
          reason?: string | null
          requested_at?: string | null
          status?: string
          tenant_id: string
          updated_at?: string | null
          user_id: string
        }
        Update: {
          admin_id?: string | null
          completed_at?: string | null
          created_at?: string | null
          id?: string
          initiated_by?: string
          reason?: string | null
          requested_at?: string | null
          status?: string
          tenant_id?: string
          updated_at?: string | null
          user_id?: string
        }
        Relationships: []
      }
      achievements: {
        Row: {
          achievement_type: string | null
          created_at: string | null
          description: string | null
          id: string
          profile_id: string | null
          tenant_id: string
          title: string
          updated_at: string | null
          url: string | null
          year: number | null
        }
        Insert: {
          achievement_type?: string | null
          created_at?: string | null
          description?: string | null
          id?: string
          profile_id?: string | null
          tenant_id: string
          title: string
          updated_at?: string | null
          url?: string | null
          year?: number | null
        }
        Update: {
          achievement_type?: string | null
          created_at?: string | null
          description?: string | null
          id?: string
          profile_id?: string | null
          tenant_id?: string
          title?: string
          updated_at?: string | null
          url?: string | null
          year?: number | null
        }
        Relationships: []
      }
      activity_log: {
        Row: {
          activity_type: string
          created_at: string
          description: string
          id: string
          metadata: Json | null
          tenant_id: string
          user_id: string | null
        }
        Insert: {
          activity_type: string
          created_at?: string
          description: string
          id?: string
          metadata?: Json | null
          tenant_id: string
          user_id?: string | null
        }
        Update: {
          activity_type?: string
          created_at?: string
          description?: string
          id?: string
          metadata?: Json | null
          tenant_id?: string
          user_id?: string | null
        }
        Relationships: []
      }
      activity_logs: {
        Row: {
          action: string
          created_at: string | null
          details: Json | null
          entity_id: string
          entity_type: string
          id: string
          profile_id: string | null
          tenant_id: string
        }
        Insert: {
          action: string
          created_at?: string | null
          details?: Json | null
          entity_id: string
          entity_type: string
          id?: string
          profile_id?: string | null
          tenant_id: string
        }
        Update: {
          action?: string
          created_at?: string | null
          details?: Json | null
          entity_id?: string
          entity_type?: string
          id?: string
          profile_id?: string | null
          tenant_id?: string
        }
        Relationships: []
      }
      admin_actions: {
        Row: {
          action_code: string
          actor_id: string
          after_data: Json | null
          before_data: Json | null
          created_at: string
          id: string
          metadata: Json
          target_id: string | null
          target_type: string | null
          tenant_id: string
        }
        Insert: {
          action_code: string
          actor_id: string
          after_data?: Json | null
          before_data?: Json | null
          created_at?: string
          id?: string
          metadata?: Json
          target_id?: string | null
          target_type?: string | null
          tenant_id: string
        }
        Update: {
          action_code?: string
          actor_id?: string
          after_data?: Json | null
          before_data?: Json | null
          created_at?: string
          id?: string
          metadata?: Json
          target_id?: string | null
          target_type?: string | null
          tenant_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "admin_actions_actor_id_fkey"
            columns: ["actor_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "admin_actions_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      admin_analytics_audit_log: {
        Row: {
          admin_id: string | null
          created_at: string
          function_name: string
          id: string
          parameters: Json | null
          tenant_id: string
        }
        Insert: {
          admin_id?: string | null
          created_at?: string
          function_name: string
          id?: string
          parameters?: Json | null
          tenant_id: string
        }
        Update: {
          admin_id?: string | null
          created_at?: string
          function_name?: string
          id?: string
          parameters?: Json | null
          tenant_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "admin_analytics_audit_log_admin_id_fkey"
            columns: ["admin_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "admin_analytics_audit_log_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      admin_deletion_audit_log: {
        Row: {
          actor_id: string
          context: Json | null
          created_at: string
          deletion_type: string
          id: string
          reason: string | null
          target_user_id: string
          tenant_id: string
        }
        Insert: {
          actor_id: string
          context?: Json | null
          created_at?: string
          deletion_type: string
          id?: string
          reason?: string | null
          target_user_id: string
          tenant_id: string
        }
        Update: {
          actor_id?: string
          context?: Json | null
          created_at?: string
          deletion_type?: string
          id?: string
          reason?: string | null
          target_user_id?: string
          tenant_id?: string
        }
        Relationships: []
      }
      admin_impersonation_sessions: {
        Row: {
          admin_id: string
          ended_at: string | null
          expires_at: string | null
          id: string
          ip_address: string | null
          metadata: Json | null
          session_token: string | null
          started_at: string | null
          target_user_id: string
          tenant_id: string
          user_agent: string | null
        }
        Insert: {
          admin_id: string
          ended_at?: string | null
          expires_at?: string | null
          id?: string
          ip_address?: string | null
          metadata?: Json | null
          session_token?: string | null
          started_at?: string | null
          target_user_id: string
          tenant_id: string
          user_agent?: string | null
        }
        Update: {
          admin_id?: string
          ended_at?: string | null
          expires_at?: string | null
          id?: string
          ip_address?: string | null
          metadata?: Json | null
          session_token?: string | null
          started_at?: string | null
          target_user_id?: string
          tenant_id?: string
          user_agent?: string | null
        }
        Relationships: []
      }
      admin_invalid_degree_programs_audit: {
        Row: {
          id: string
          old_degree_program: string | null
          snapshot_at: string | null
          tenant_id: string
        }
        Insert: {
          id: string
          old_degree_program?: string | null
          snapshot_at?: string | null
          tenant_id: string
        }
        Update: {
          id?: string
          old_degree_program?: string | null
          snapshot_at?: string | null
          tenant_id?: string
        }
        Relationships: []
      }
      admin_narratives: {
        Row: {
          admin_id: string | null
          college_id: string | null
          expires_at: string | null
          generated_at: string | null
          id: string
          narrative_json: Json | null
          tenant_id: string
        }
        Insert: {
          admin_id?: string | null
          college_id?: string | null
          expires_at?: string | null
          generated_at?: string | null
          id?: string
          narrative_json?: Json | null
          tenant_id: string
        }
        Update: {
          admin_id?: string | null
          college_id?: string | null
          expires_at?: string | null
          generated_at?: string | null
          id?: string
          narrative_json?: Json | null
          tenant_id?: string
        }
        Relationships: []
      }
      admin_notifications: {
        Row: {
          created_at: string
          created_by: string | null
          entity_id: string | null
          entity_type: string
          id: string
          is_read: boolean
          message: string | null
          notification_type: string
          tenant_id: string
        }
        Insert: {
          created_at?: string
          created_by?: string | null
          entity_id?: string | null
          entity_type: string
          id?: string
          is_read?: boolean
          message?: string | null
          notification_type?: string
          tenant_id: string
        }
        Update: {
          created_at?: string
          created_by?: string | null
          entity_id?: string | null
          entity_type?: string
          id?: string
          is_read?: boolean
          message?: string | null
          notification_type?: string
          tenant_id?: string
        }
        Relationships: []
      }
      ai_usage_logs: {
        Row: {
          action: string
          college_id: string | null
          created_at: string
          error_message: string | null
          feature: string
          id: string
          input_length: number | null
          input_tokens: number | null
          metadata: Json | null
          model_used: string | null
          output_summary: string | null
          output_tokens: number | null
          status: string
          tenant_id: string
          user_id: string | null
        }
        Insert: {
          action: string
          college_id?: string | null
          created_at?: string
          error_message?: string | null
          feature: string
          id?: string
          input_length?: number | null
          input_tokens?: number | null
          metadata?: Json | null
          model_used?: string | null
          output_summary?: string | null
          output_tokens?: number | null
          status?: string
          tenant_id: string
          user_id?: string | null
        }
        Update: {
          action?: string
          college_id?: string | null
          created_at?: string
          error_message?: string | null
          feature?: string
          id?: string
          input_length?: number | null
          input_tokens?: number | null
          metadata?: Json | null
          model_used?: string | null
          output_summary?: string | null
          output_tokens?: number | null
          status?: string
          tenant_id?: string
          user_id?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "ai_usage_logs_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "ai_usage_logs_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      alert_transition_suggestions: {
        Row: {
          alert_id: string
          created_at: string | null
          current_experience_level: string | null
          current_keywords: string[] | null
          current_max_salary: number | null
          current_min_salary: number | null
          id: string
          reasoning: string | null
          responded_at: string | null
          status: string
          suggested_experience_level: string
          suggested_keywords: string[] | null
          suggested_max_salary: number
          suggested_min_salary: number
          tenant_id: string
          user_id: string
        }
        Insert: {
          alert_id: string
          created_at?: string | null
          current_experience_level?: string | null
          current_keywords?: string[] | null
          current_max_salary?: number | null
          current_min_salary?: number | null
          id?: string
          reasoning?: string | null
          responded_at?: string | null
          status?: string
          suggested_experience_level: string
          suggested_keywords?: string[] | null
          suggested_max_salary: number
          suggested_min_salary: number
          tenant_id: string
          user_id: string
        }
        Update: {
          alert_id?: string
          created_at?: string | null
          current_experience_level?: string | null
          current_keywords?: string[] | null
          current_max_salary?: number | null
          current_min_salary?: number | null
          id?: string
          reasoning?: string | null
          responded_at?: string | null
          status?: string
          suggested_experience_level?: string
          suggested_keywords?: string[] | null
          suggested_max_salary?: number
          suggested_min_salary?: number
          tenant_id?: string
          user_id?: string
        }
        Relationships: []
      }
      alumni_giving_audit_events: {
        Row: {
          action_code: string
          action_label: string
          actor_id: string
          actor_role: string | null
          contribution_id: string | null
          created_at: string
          giving_item_id: string | null
          id: string
          metadata: Json | null
          new_values: Json | null
          old_values: Json | null
          source: string
          tenant_id: string
        }
        Insert: {
          action_code: string
          action_label: string
          actor_id: string
          actor_role?: string | null
          contribution_id?: string | null
          created_at?: string
          giving_item_id?: string | null
          id?: string
          metadata?: Json | null
          new_values?: Json | null
          old_values?: Json | null
          source?: string
          tenant_id: string
        }
        Update: {
          action_code?: string
          action_label?: string
          actor_id?: string
          actor_role?: string | null
          contribution_id?: string | null
          created_at?: string
          giving_item_id?: string | null
          id?: string
          metadata?: Json | null
          new_values?: Json | null
          old_values?: Json | null
          source?: string
          tenant_id?: string
        }
        Relationships: []
      }
      alumni_giving_contributions: {
        Row: {
          amount: number
          contributor_id: string
          contributor_note: string | null
          created_at: string
          currency: string
          giving_item_id: string
          id: string
          is_anonymous: boolean
          legacy_source_id: string | null
          legacy_source_type: string | null
          proof_reference: string | null
          proof_upload_url: string | null
          status: Database["public"]["Enums"]["alumni_giving_contribution_status"]
          submitted_at: string | null
          tenant_id: string
          updated_at: string
          verification_notes: string | null
          verified_at: string | null
          verified_by: string | null
        }
        Insert: {
          amount: number
          contributor_id: string
          contributor_note?: string | null
          created_at?: string
          currency?: string
          giving_item_id: string
          id?: string
          is_anonymous?: boolean
          legacy_source_id?: string | null
          legacy_source_type?: string | null
          proof_reference?: string | null
          proof_upload_url?: string | null
          status?: Database["public"]["Enums"]["alumni_giving_contribution_status"]
          submitted_at?: string | null
          tenant_id: string
          updated_at?: string
          verification_notes?: string | null
          verified_at?: string | null
          verified_by?: string | null
        }
        Update: {
          amount?: number
          contributor_id?: string
          contributor_note?: string | null
          created_at?: string
          currency?: string
          giving_item_id?: string
          id?: string
          is_anonymous?: boolean
          legacy_source_id?: string | null
          legacy_source_type?: string | null
          proof_reference?: string | null
          proof_upload_url?: string | null
          status?: Database["public"]["Enums"]["alumni_giving_contribution_status"]
          submitted_at?: string | null
          tenant_id?: string
          updated_at?: string
          verification_notes?: string | null
          verified_at?: string | null
          verified_by?: string | null
        }
        Relationships: []
      }
      alumni_giving_item_links: {
        Row: {
          created_at: string
          display_context: string
          giving_item_id: string
          id: string
          is_primary: boolean
          link_type: Database["public"]["Enums"]["alumni_giving_item_link_type"]
          linked_entity_id: string
          tenant_id: string
        }
        Insert: {
          created_at?: string
          display_context?: string
          giving_item_id: string
          id?: string
          is_primary?: boolean
          link_type: Database["public"]["Enums"]["alumni_giving_item_link_type"]
          linked_entity_id: string
          tenant_id: string
        }
        Update: {
          created_at?: string
          display_context?: string
          giving_item_id?: string
          id?: string
          is_primary?: boolean
          link_type?: Database["public"]["Enums"]["alumni_giving_item_link_type"]
          linked_entity_id?: string
          tenant_id?: string
        }
        Relationships: []
      }
      alumni_giving_items: {
        Row: {
          allow_anonymous: boolean
          allow_employers: boolean
          allow_students: boolean
          compliance_disclaimer: string | null
          created_at: string
          created_by: string
          currency: string
          description: string | null
          ends_at: string | null
          goal_amount: number | null
          id: string
          is_refundable: boolean
          legacy_source_id: string | null
          legacy_source_type: string | null
          manual_instructions: string | null
          payment_mode: Database["public"]["Enums"]["alumni_giving_payment_mode"]
          purpose_type: Database["public"]["Enums"]["alumni_giving_item_purpose_type"]
          reference_label: string | null
          refund_policy: string | null
          requires_proof: boolean
          review_notes: string | null
          reviewed_at: string | null
          reviewed_by: string | null
          starts_at: string | null
          status: Database["public"]["Enums"]["alumni_giving_item_status"]
          tenant_id: string
          title: string
          updated_at: string
        }
        Insert: {
          allow_anonymous?: boolean
          allow_employers?: boolean
          allow_students?: boolean
          compliance_disclaimer?: string | null
          created_at?: string
          created_by: string
          currency?: string
          description?: string | null
          ends_at?: string | null
          goal_amount?: number | null
          id?: string
          is_refundable?: boolean
          legacy_source_id?: string | null
          legacy_source_type?: string | null
          manual_instructions?: string | null
          payment_mode?: Database["public"]["Enums"]["alumni_giving_payment_mode"]
          purpose_type?: Database["public"]["Enums"]["alumni_giving_item_purpose_type"]
          reference_label?: string | null
          refund_policy?: string | null
          requires_proof?: boolean
          review_notes?: string | null
          reviewed_at?: string | null
          reviewed_by?: string | null
          starts_at?: string | null
          status?: Database["public"]["Enums"]["alumni_giving_item_status"]
          tenant_id: string
          title: string
          updated_at?: string
        }
        Update: {
          allow_anonymous?: boolean
          allow_employers?: boolean
          allow_students?: boolean
          compliance_disclaimer?: string | null
          created_at?: string
          created_by?: string
          currency?: string
          description?: string | null
          ends_at?: string | null
          goal_amount?: number | null
          id?: string
          is_refundable?: boolean
          legacy_source_id?: string | null
          legacy_source_type?: string | null
          manual_instructions?: string | null
          payment_mode?: Database["public"]["Enums"]["alumni_giving_payment_mode"]
          purpose_type?: Database["public"]["Enums"]["alumni_giving_item_purpose_type"]
          reference_label?: string | null
          refund_policy?: string | null
          requires_proof?: boolean
          review_notes?: string | null
          reviewed_at?: string | null
          reviewed_by?: string | null
          starts_at?: string | null
          status?: Database["public"]["Enums"]["alumni_giving_item_status"]
          tenant_id?: string
          title?: string
          updated_at?: string
        }
        Relationships: []
      }
      alumni_profiles: {
        Row: {
          created_at: string
          current_company: string | null
          current_job_title: string | null
          degree: string | null
          graduation_year: number | null
          id: string
          is_public: boolean
          location: string | null
          profile_id: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          current_company?: string | null
          current_job_title?: string | null
          degree?: string | null
          graduation_year?: number | null
          id?: string
          is_public?: boolean
          location?: string | null
          profile_id: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          current_company?: string | null
          current_job_title?: string | null
          degree?: string | null
          graduation_year?: number | null
          id?: string
          is_public?: boolean
          location?: string | null
          profile_id?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "alumni_profiles_profile_id_fkey"
            columns: ["profile_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "alumni_profiles_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      alumni_referrals: {
        Row: {
          applicant_id: string | null
          converted_to_application_at: string | null
          converted_to_offer_at: string | null
          created_at: string
          id: string
          job_application_id: string | null
          job_id: string
          outcome_status: string | null
          shared_by_profile_id: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          applicant_id?: string | null
          converted_to_application_at?: string | null
          converted_to_offer_at?: string | null
          created_at?: string
          id?: string
          job_application_id?: string | null
          job_id: string
          outcome_status?: string | null
          shared_by_profile_id: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          applicant_id?: string | null
          converted_to_application_at?: string | null
          converted_to_offer_at?: string | null
          created_at?: string
          id?: string
          job_application_id?: string | null
          job_id?: string
          outcome_status?: string | null
          shared_by_profile_id?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: []
      }
      api_versions: {
        Row: {
          created_at: string
          id: string
          is_active: boolean
          release_notes: string | null
          status: string
          sunset_at: string | null
          tenant_id: string
          updated_at: string
          version: string
        }
        Insert: {
          created_at?: string
          id?: string
          is_active?: boolean
          release_notes?: string | null
          status?: string
          sunset_at?: string | null
          tenant_id: string
          updated_at?: string
          version: string
        }
        Update: {
          created_at?: string
          id?: string
          is_active?: boolean
          release_notes?: string | null
          status?: string
          sunset_at?: string | null
          tenant_id?: string
          updated_at?: string
          version?: string
        }
        Relationships: []
      }
      application_insights: {
        Row: {
          application_id: string
          created_at: string | null
          gap_analysis: string
          id: string
          next_steps: string[]
          similar_roles: string[]
          tenant_id: string
          user_id: string
        }
        Insert: {
          application_id: string
          created_at?: string | null
          gap_analysis: string
          id?: string
          next_steps?: string[]
          similar_roles?: string[]
          tenant_id: string
          user_id: string
        }
        Update: {
          application_id?: string
          created_at?: string | null
          gap_analysis?: string
          id?: string
          next_steps?: string[]
          similar_roles?: string[]
          tenant_id?: string
          user_id?: string
        }
        Relationships: []
      }
      audit_events: {
        Row: {
          action_code: string
          actor_id: string | null
          actor_platform_role:
            | Database["public"]["Enums"]["platform_role_enum"]
            | null
          actor_tenant_role:
            | Database["public"]["Enums"]["tenant_role_enum"]
            | null
          after_data: Json | null
          before_data: Json | null
          created_at: string
          entity_id: string | null
          entity_type: string | null
          id: string
          ip_hash: string | null
          metadata: Json
          request_id: string | null
          scope_type: Database["public"]["Enums"]["audit_scope_type_enum"]
          tenant_id: string
          user_agent_hash: string | null
        }
        Insert: {
          action_code: string
          actor_id?: string | null
          actor_platform_role?:
            | Database["public"]["Enums"]["platform_role_enum"]
            | null
          actor_tenant_role?:
            | Database["public"]["Enums"]["tenant_role_enum"]
            | null
          after_data?: Json | null
          before_data?: Json | null
          created_at?: string
          entity_id?: string | null
          entity_type?: string | null
          id?: string
          ip_hash?: string | null
          metadata?: Json
          request_id?: string | null
          scope_type: Database["public"]["Enums"]["audit_scope_type_enum"]
          tenant_id: string
          user_agent_hash?: string | null
        }
        Update: {
          action_code?: string
          actor_id?: string | null
          actor_platform_role?:
            | Database["public"]["Enums"]["platform_role_enum"]
            | null
          actor_tenant_role?:
            | Database["public"]["Enums"]["tenant_role_enum"]
            | null
          after_data?: Json | null
          before_data?: Json | null
          created_at?: string
          entity_id?: string | null
          entity_type?: string | null
          id?: string
          ip_hash?: string | null
          metadata?: Json
          request_id?: string | null
          scope_type?: Database["public"]["Enums"]["audit_scope_type_enum"]
          tenant_id?: string
          user_agent_hash?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "audit_events_actor_id_fkey"
            columns: ["actor_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "audit_events_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      auth_config: {
        Row: {
          description: string | null
          id: string
          key: string
          tenant_id: string
          updated_at: string | null
          value: string | null
        }
        Insert: {
          description?: string | null
          id?: string
          key: string
          tenant_id: string
          updated_at?: string | null
          value?: string | null
        }
        Update: {
          description?: string | null
          id?: string
          key?: string
          tenant_id?: string
          updated_at?: string | null
          value?: string | null
        }
        Relationships: []
      }
      auth_deletion_queue: {
        Row: {
          error_message: string | null
          id: string
          processed_at: string | null
          requested_at: string
          requested_by: string
          tenant_id: string
          user_id: string
        }
        Insert: {
          error_message?: string | null
          id?: string
          processed_at?: string | null
          requested_at?: string
          requested_by: string
          tenant_id: string
          user_id: string
        }
        Update: {
          error_message?: string | null
          id?: string
          processed_at?: string | null
          requested_at?: string
          requested_by?: string
          tenant_id?: string
          user_id?: string
        }
        Relationships: []
      }
      avatar_oauth_backup: {
        Row: {
          about: string | null
          account_type: string | null
          achievements: Json | null
          admin_notes: string | null
          alumni_verification_status: string | null
          approval_reason: string | null
          approval_reviewed_at: string | null
          approval_reviewed_by: string | null
          approval_status:
            | Database["public"]["Enums"]["profile_approval_status"]
            | null
          approved_at: string | null
          avatar_path: string | null
          avatar_source: string | null
          avatar_storage_bucket: string | null
          avatar_url: string | null
          batch: string | null
          batch_year: number | null
          bio: string | null
          biography: string | null
          clarification_comment: string | null
          company: string | null
          company_location: string | null
          company_name: string | null
          company_size: string | null
          company_website: string | null
          created_at: string | null
          current_company: string | null
          current_job_title: string | null
          current_location: string | null
          current_position: string | null
          date_of_birth: string | null
          degree: string | null
          degree_code: string | null
          degree_program: string | null
          deleted_at: string | null
          deleted_by: string | null
          department: string | null
          department_id: string | null
          education: Json | null
          email: string | null
          expected_graduation_year: number | null
          experience: string | null
          extra: Json | null
          first_name: string | null
          full_name: string | null
          github_url: string | null
          graduation_year: number | null
          headline: string | null
          id: string
          industry: string | null
          interests: Json | null
          is_active: boolean | null
          is_admin: boolean | null
          is_approved: boolean | null
          is_available_for_mentorship: boolean | null
          is_deleted: boolean | null
          is_employer: boolean | null
          is_hidden: boolean | null
          is_mentor: boolean | null
          is_online: boolean | null
          is_profile_complete: boolean | null
          is_verified: boolean | null
          job_title: string | null
          languages: string[] | null
          last_name: string | null
          last_seen: string | null
          linkedin_url: string | null
          location: string | null
          location_city: string | null
          location_country: string | null
          major: string | null
          major_specialization: string | null
          mentee_status: string | null
          mentor_availability: string | null
          mentor_status: string | null
          mentor_topics: string[] | null
          mentorship_topics: string[] | null
          phone: string | null
          phone_number: string | null
          positions: Json | null
          primary_role: string | null
          privacy_level: string | null
          privacy_settings: Json | null
          profession: string | null
          rejected_by: string | null
          rejection_comment: string | null
          rejection_date: string | null
          rejection_reason: string | null
          resume_url: string | null
          role: Database["public"]["Enums"]["app_role_enum"] | null
          show_in_directory: boolean | null
          skills: Json | null
          social_links: Json | null
          specialization: string | null
          student_id: string | null
          tenant_id: string
          twitter_url: string | null
          updated_at: string | null
          username: string | null
          verification_document_url: string | null
          verification_notes: string | null
          verification_reviewed_at: string | null
          verification_reviewed_by: string | null
          verified: boolean | null
          verified_at: string | null
          verified_by: string | null
          visibility: string | null
          wants_job_alerts: boolean | null
          website: string | null
          website_url: string | null
          work_experience: Json | null
          years_experience: number | null
        }
        Insert: {
          about?: string | null
          account_type?: string | null
          achievements?: Json | null
          admin_notes?: string | null
          alumni_verification_status?: string | null
          approval_reason?: string | null
          approval_reviewed_at?: string | null
          approval_reviewed_by?: string | null
          approval_status?:
            | Database["public"]["Enums"]["profile_approval_status"]
            | null
          approved_at?: string | null
          avatar_path?: string | null
          avatar_source?: string | null
          avatar_storage_bucket?: string | null
          avatar_url?: string | null
          batch?: string | null
          batch_year?: number | null
          bio?: string | null
          biography?: string | null
          clarification_comment?: string | null
          company?: string | null
          company_location?: string | null
          company_name?: string | null
          company_size?: string | null
          company_website?: string | null
          created_at?: string | null
          current_company?: string | null
          current_job_title?: string | null
          current_location?: string | null
          current_position?: string | null
          date_of_birth?: string | null
          degree?: string | null
          degree_code?: string | null
          degree_program?: string | null
          deleted_at?: string | null
          deleted_by?: string | null
          department?: string | null
          department_id?: string | null
          education?: Json | null
          email?: string | null
          expected_graduation_year?: number | null
          experience?: string | null
          extra?: Json | null
          first_name?: string | null
          full_name?: string | null
          github_url?: string | null
          graduation_year?: number | null
          headline?: string | null
          id: string
          industry?: string | null
          interests?: Json | null
          is_active?: boolean | null
          is_admin?: boolean | null
          is_approved?: boolean | null
          is_available_for_mentorship?: boolean | null
          is_deleted?: boolean | null
          is_employer?: boolean | null
          is_hidden?: boolean | null
          is_mentor?: boolean | null
          is_online?: boolean | null
          is_profile_complete?: boolean | null
          is_verified?: boolean | null
          job_title?: string | null
          languages?: string[] | null
          last_name?: string | null
          last_seen?: string | null
          linkedin_url?: string | null
          location?: string | null
          location_city?: string | null
          location_country?: string | null
          major?: string | null
          major_specialization?: string | null
          mentee_status?: string | null
          mentor_availability?: string | null
          mentor_status?: string | null
          mentor_topics?: string[] | null
          mentorship_topics?: string[] | null
          phone?: string | null
          phone_number?: string | null
          positions?: Json | null
          primary_role?: string | null
          privacy_level?: string | null
          privacy_settings?: Json | null
          profession?: string | null
          rejected_by?: string | null
          rejection_comment?: string | null
          rejection_date?: string | null
          rejection_reason?: string | null
          resume_url?: string | null
          role?: Database["public"]["Enums"]["app_role_enum"] | null
          show_in_directory?: boolean | null
          skills?: Json | null
          social_links?: Json | null
          specialization?: string | null
          student_id?: string | null
          tenant_id: string
          twitter_url?: string | null
          updated_at?: string | null
          username?: string | null
          verification_document_url?: string | null
          verification_notes?: string | null
          verification_reviewed_at?: string | null
          verification_reviewed_by?: string | null
          verified?: boolean | null
          verified_at?: string | null
          verified_by?: string | null
          visibility?: string | null
          wants_job_alerts?: boolean | null
          website?: string | null
          website_url?: string | null
          work_experience?: Json | null
          years_experience?: number | null
        }
        Update: {
          about?: string | null
          account_type?: string | null
          achievements?: Json | null
          admin_notes?: string | null
          alumni_verification_status?: string | null
          approval_reason?: string | null
          approval_reviewed_at?: string | null
          approval_reviewed_by?: string | null
          approval_status?:
            | Database["public"]["Enums"]["profile_approval_status"]
            | null
          approved_at?: string | null
          avatar_path?: string | null
          avatar_source?: string | null
          avatar_storage_bucket?: string | null
          avatar_url?: string | null
          batch?: string | null
          batch_year?: number | null
          bio?: string | null
          biography?: string | null
          clarification_comment?: string | null
          company?: string | null
          company_location?: string | null
          company_name?: string | null
          company_size?: string | null
          company_website?: string | null
          created_at?: string | null
          current_company?: string | null
          current_job_title?: string | null
          current_location?: string | null
          current_position?: string | null
          date_of_birth?: string | null
          degree?: string | null
          degree_code?: string | null
          degree_program?: string | null
          deleted_at?: string | null
          deleted_by?: string | null
          department?: string | null
          department_id?: string | null
          education?: Json | null
          email?: string | null
          expected_graduation_year?: number | null
          experience?: string | null
          extra?: Json | null
          first_name?: string | null
          full_name?: string | null
          github_url?: string | null
          graduation_year?: number | null
          headline?: string | null
          id?: string
          industry?: string | null
          interests?: Json | null
          is_active?: boolean | null
          is_admin?: boolean | null
          is_approved?: boolean | null
          is_available_for_mentorship?: boolean | null
          is_deleted?: boolean | null
          is_employer?: boolean | null
          is_hidden?: boolean | null
          is_mentor?: boolean | null
          is_online?: boolean | null
          is_profile_complete?: boolean | null
          is_verified?: boolean | null
          job_title?: string | null
          languages?: string[] | null
          last_name?: string | null
          last_seen?: string | null
          linkedin_url?: string | null
          location?: string | null
          location_city?: string | null
          location_country?: string | null
          major?: string | null
          major_specialization?: string | null
          mentee_status?: string | null
          mentor_availability?: string | null
          mentor_status?: string | null
          mentor_topics?: string[] | null
          mentorship_topics?: string[] | null
          phone?: string | null
          phone_number?: string | null
          positions?: Json | null
          primary_role?: string | null
          privacy_level?: string | null
          privacy_settings?: Json | null
          profession?: string | null
          rejected_by?: string | null
          rejection_comment?: string | null
          rejection_date?: string | null
          rejection_reason?: string | null
          resume_url?: string | null
          role?: Database["public"]["Enums"]["app_role_enum"] | null
          show_in_directory?: boolean | null
          skills?: Json | null
          social_links?: Json | null
          specialization?: string | null
          student_id?: string | null
          tenant_id?: string
          twitter_url?: string | null
          updated_at?: string | null
          username?: string | null
          verification_document_url?: string | null
          verification_notes?: string | null
          verification_reviewed_at?: string | null
          verification_reviewed_by?: string | null
          verified?: boolean | null
          verified_at?: string | null
          verified_by?: string | null
          visibility?: string | null
          wants_job_alerts?: boolean | null
          website?: string | null
          website_url?: string | null
          work_experience?: Json | null
          years_experience?: number | null
        }
        Relationships: []
      }
      avatar_upload_log: {
        Row: {
          id: string
          tenant_id: string
          uploaded_at: string
          user_id: string
        }
        Insert: {
          id?: string
          tenant_id: string
          uploaded_at?: string
          user_id: string
        }
        Update: {
          id?: string
          tenant_id?: string
          uploaded_at?: string
          user_id?: string
        }
        Relationships: []
      }
      blocked_user_actions_log: {
        Row: {
          action_type: string
          actions_taken: Json
          id: string
          performed_at: string | null
          performed_by: string
          tenant_id: string
          user_id: string
        }
        Insert: {
          action_type: string
          actions_taken: Json
          id?: string
          performed_at?: string | null
          performed_by: string
          tenant_id: string
          user_id: string
        }
        Update: {
          action_type?: string
          actions_taken?: Json
          id?: string
          performed_at?: string | null
          performed_by?: string
          tenant_id?: string
          user_id?: string
        }
        Relationships: []
      }
      calendar_consent_audit: {
        Row: {
          action: string
          created_at: string | null
          id: string
          ip_address: string | null
          new_calendar_sync_enabled: boolean | null
          new_calendar_sync_provider: string | null
          old_calendar_sync_enabled: boolean | null
          old_calendar_sync_provider: string | null
          tenant_id: string
          user_agent: string | null
          user_id: string
        }
        Insert: {
          action: string
          created_at?: string | null
          id?: string
          ip_address?: string | null
          new_calendar_sync_enabled?: boolean | null
          new_calendar_sync_provider?: string | null
          old_calendar_sync_enabled?: boolean | null
          old_calendar_sync_provider?: string | null
          tenant_id: string
          user_agent?: string | null
          user_id: string
        }
        Update: {
          action?: string
          created_at?: string | null
          id?: string
          ip_address?: string | null
          new_calendar_sync_enabled?: boolean | null
          new_calendar_sync_provider?: string | null
          old_calendar_sync_enabled?: boolean | null
          old_calendar_sync_provider?: string | null
          tenant_id?: string
          user_agent?: string | null
          user_id?: string
        }
        Relationships: []
      }
      campaign_contributions: {
        Row: {
          amount: number
          campaign_id: string
          contributor_id: string
          created_at: string | null
          currency: string
          donor_note: string | null
          id: string
          is_anonymous: boolean | null
          proof_reference: string | null
          proof_upload_url: string | null
          status: Database["public"]["Enums"]["contribution_status"] | null
          submitted_at: string | null
          tenant_id: string
          updated_at: string | null
          verification_notes: string | null
          verified_at: string | null
          verified_by: string | null
        }
        Insert: {
          amount: number
          campaign_id: string
          contributor_id: string
          created_at?: string | null
          currency?: string
          donor_note?: string | null
          id?: string
          is_anonymous?: boolean | null
          proof_reference?: string | null
          proof_upload_url?: string | null
          status?: Database["public"]["Enums"]["contribution_status"] | null
          submitted_at?: string | null
          tenant_id: string
          updated_at?: string | null
          verification_notes?: string | null
          verified_at?: string | null
          verified_by?: string | null
        }
        Update: {
          amount?: number
          campaign_id?: string
          contributor_id?: string
          created_at?: string | null
          currency?: string
          donor_note?: string | null
          id?: string
          is_anonymous?: boolean | null
          proof_reference?: string | null
          proof_upload_url?: string | null
          status?: Database["public"]["Enums"]["contribution_status"] | null
          submitted_at?: string | null
          tenant_id?: string
          updated_at?: string | null
          verification_notes?: string | null
          verified_at?: string | null
          verified_by?: string | null
        }
        Relationships: []
      }
      clarification_requests: {
        Row: {
          comment: string | null
          created_at: string | null
          id: string
          tenant_id: string
          user_id: string | null
        }
        Insert: {
          comment?: string | null
          created_at?: string | null
          id?: string
          tenant_id: string
          user_id?: string | null
        }
        Update: {
          comment?: string | null
          created_at?: string | null
          id?: string
          tenant_id?: string
          user_id?: string | null
        }
        Relationships: []
      }
      companies: {
        Row: {
          created_at: string
          created_by: string | null
          description: string | null
          id: string
          is_featured: boolean
          logo_url: string | null
          name: string
          status: string
          tenant_id: string
          updated_at: string
          website: string | null
        }
        Insert: {
          created_at?: string
          created_by?: string | null
          description?: string | null
          id?: string
          is_featured?: boolean
          logo_url?: string | null
          name: string
          status?: string
          tenant_id: string
          updated_at?: string
          website?: string | null
        }
        Update: {
          created_at?: string
          created_by?: string | null
          description?: string | null
          id?: string
          is_featured?: boolean
          logo_url?: string | null
          name?: string
          status?: string
          tenant_id?: string
          updated_at?: string
          website?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "companies_created_by_fkey"
            columns: ["created_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "companies_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      company_team_members: {
        Row: {
          company_id: string
          created_at: string
          id: string
          is_active: boolean
          is_primary_contact: boolean
          role: string
          tenant_id: string
          tenant_membership_id: string | null
          updated_at: string
          user_id: string
        }
        Insert: {
          company_id: string
          created_at?: string
          id?: string
          is_active?: boolean
          is_primary_contact?: boolean
          role?: string
          tenant_id: string
          tenant_membership_id?: string | null
          updated_at?: string
          user_id: string
        }
        Update: {
          company_id?: string
          created_at?: string
          id?: string
          is_active?: boolean
          is_primary_contact?: boolean
          role?: string
          tenant_id?: string
          tenant_membership_id?: string | null
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "company_team_members_company_id_fkey"
            columns: ["company_id"]
            isOneToOne: false
            referencedRelation: "companies"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "company_team_members_tenant_membership_id_fkey"
            columns: ["tenant_membership_id"]
            isOneToOne: false
            referencedRelation: "tenant_memberships"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "company_team_members_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      connections: {
        Row: {
          addressee_id: string | null
          created_at: string | null
          e2e_run_id: string | null
          id: string
          recipient_id: string | null
          requester_id: string | null
          status: string | null
          tenant_id: string
          updated_at: string | null
          version: number | null
        }
        Insert: {
          addressee_id?: string | null
          created_at?: string | null
          e2e_run_id?: string | null
          id?: string
          recipient_id?: string | null
          requester_id?: string | null
          status?: string | null
          tenant_id: string
          updated_at?: string | null
          version?: number | null
        }
        Update: {
          addressee_id?: string | null
          created_at?: string | null
          e2e_run_id?: string | null
          id?: string
          recipient_id?: string | null
          requester_id?: string | null
          status?: string | null
          tenant_id?: string
          updated_at?: string | null
          version?: number | null
        }
        Relationships: []
      }
      consent_versions: {
        Row: {
          consent_key: string
          content: string
          created_at: string
          effective_from: string
          effective_until: string | null
          id: string
          is_active: boolean
          tenant_id: string
          title: string
          updated_at: string
          version: string
        }
        Insert: {
          consent_key: string
          content: string
          created_at?: string
          effective_from?: string
          effective_until?: string | null
          id?: string
          is_active?: boolean
          tenant_id: string
          title: string
          updated_at?: string
          version: string
        }
        Update: {
          consent_key?: string
          content?: string
          created_at?: string
          effective_from?: string
          effective_until?: string | null
          id?: string
          is_active?: boolean
          tenant_id?: string
          title?: string
          updated_at?: string
          version?: string
        }
        Relationships: []
      }
      contact_submissions: {
        Row: {
          created_at: string
          email: string
          id: string
          message: string
          name: string
          role: string | null
          status: string
          subject: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          email: string
          id?: string
          message: string
          name: string
          role?: string | null
          status?: string
          subject: string
          tenant_id?: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          email?: string
          id?: string
          message?: string
          name?: string
          role?: string | null
          status?: string
          subject?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "contact_submissions_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      content_approvals: {
        Row: {
          content_data: Json | null
          content_type: string
          created_at: string | null
          creator_id: string
          id: number
          rejection_reason: string | null
          reviewed_at: string | null
          reviewer_id: string | null
          status: string
          tenant_id: string
        }
        Insert: {
          content_data?: Json | null
          content_type: string
          created_at?: string | null
          creator_id: string
          id?: never
          rejection_reason?: string | null
          reviewed_at?: string | null
          reviewer_id?: string | null
          status?: string
          tenant_id?: string
        }
        Update: {
          content_data?: Json | null
          content_type?: string
          created_at?: string | null
          creator_id?: string
          id?: never
          rejection_reason?: string | null
          reviewed_at?: string | null
          reviewer_id?: string | null
          status?: string
          tenant_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "content_approvals_creator_id_fkey"
            columns: ["creator_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "content_approvals_reviewer_id_fkey"
            columns: ["reviewer_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "content_approvals_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      content_moderation: {
        Row: {
          created_at: string
          entity_id: string
          entity_type: string
          id: string
          reason: string | null
          reported_by: string | null
          resolution_note: string | null
          reviewed_at: string | null
          reviewed_by: string | null
          status: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          entity_id: string
          entity_type: string
          id?: string
          reason?: string | null
          reported_by?: string | null
          resolution_note?: string | null
          reviewed_at?: string | null
          reviewed_by?: string | null
          status?: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          entity_id?: string
          entity_type?: string
          id?: string
          reason?: string | null
          reported_by?: string | null
          resolution_note?: string | null
          reviewed_at?: string | null
          reviewed_by?: string | null
          status?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "content_moderation_reported_by_fkey"
            columns: ["reported_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "content_moderation_reviewed_by_fkey"
            columns: ["reviewed_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "content_moderation_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      conversation_members: {
        Row: {
          conversation_id: string
          created_at: string
          id: string
          joined_at: string
          role: string
          tenant_id: string
          updated_at: string
          user_id: string
        }
        Insert: {
          conversation_id: string
          created_at?: string
          id?: string
          joined_at?: string
          role?: string
          tenant_id: string
          updated_at?: string
          user_id: string
        }
        Update: {
          conversation_id?: string
          created_at?: string
          id?: string
          joined_at?: string
          role?: string
          tenant_id?: string
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "conversation_members_conversation_id_fkey"
            columns: ["conversation_id"]
            isOneToOne: false
            referencedRelation: "conversations"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "conversation_members_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      conversation_participants: {
        Row: {
          conversation_id: string
          created_at: string
          id: string
          is_muted: boolean
          last_read_at: string | null
          tenant_id: string
          updated_at: string
          user_id: string
        }
        Insert: {
          conversation_id: string
          created_at?: string
          id?: string
          is_muted?: boolean
          last_read_at?: string | null
          tenant_id: string
          updated_at?: string
          user_id: string
        }
        Update: {
          conversation_id?: string
          created_at?: string
          id?: string
          is_muted?: boolean
          last_read_at?: string | null
          tenant_id?: string
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "conversation_participants_conversation_id_fkey"
            columns: ["conversation_id"]
            isOneToOne: false
            referencedRelation: "conversations"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "conversation_participants_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      conversations: {
        Row: {
          created_at: string
          created_by: string | null
          description: string | null
          id: string
          is_public: boolean
          tenant_id: string
          title: string
          type: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          created_by?: string | null
          description?: string | null
          id?: string
          is_public?: boolean
          tenant_id: string
          title: string
          type?: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          created_by?: string | null
          description?: string | null
          id?: string
          is_public?: boolean
          tenant_id?: string
          title?: string
          type?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "conversations_created_by_fkey"
            columns: ["created_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "conversations_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      cookie_consent_logs: {
        Row: {
          anonymous_session_id: string | null
          categories_accepted: string[]
          categories_rejected: string[]
          consent_version: string
          created_at: string
          id: string
          ip_address_hash: string | null
          policy_version: string
          source_page: string | null
          tenant_id: string
          user_agent_hash: string | null
          user_id: string | null
        }
        Insert: {
          anonymous_session_id?: string | null
          categories_accepted?: string[]
          categories_rejected?: string[]
          consent_version: string
          created_at?: string
          id?: string
          ip_address_hash?: string | null
          policy_version: string
          source_page?: string | null
          tenant_id: string
          user_agent_hash?: string | null
          user_id?: string | null
        }
        Update: {
          anonymous_session_id?: string | null
          categories_accepted?: string[]
          categories_rejected?: string[]
          consent_version?: string
          created_at?: string
          id?: string
          ip_address_hash?: string | null
          policy_version?: string
          source_page?: string | null
          tenant_id?: string
          user_agent_hash?: string | null
          user_id?: string | null
        }
        Relationships: []
      }
      cron_execution_log: {
        Row: {
          created_at: string
          error_message: string | null
          finished_at: string | null
          id: string
          job_name: string
          rows_affected: Json | null
          started_at: string
          status: string
          tenant_id: string
        }
        Insert: {
          created_at?: string
          error_message?: string | null
          finished_at?: string | null
          id?: string
          job_name: string
          rows_affected?: Json | null
          started_at?: string
          status: string
          tenant_id: string
        }
        Update: {
          created_at?: string
          error_message?: string | null
          finished_at?: string | null
          id?: string
          job_name?: string
          rows_affected?: Json | null
          started_at?: string
          status?: string
          tenant_id?: string
        }
        Relationships: []
      }
      csv_import_history: {
        Row: {
          created_at: string
          file_name: string | null
          file_size_bytes: number | null
          id: string
          import_batch_id: string | null
          row_count: number | null
          status: Database["public"]["Enums"]["import_status_enum"]
          tenant_id: string
          updated_at: string
          user_id: string
        }
        Insert: {
          created_at?: string
          file_name?: string | null
          file_size_bytes?: number | null
          id?: string
          import_batch_id?: string | null
          row_count?: number | null
          status?: Database["public"]["Enums"]["import_status_enum"]
          tenant_id: string
          updated_at?: string
          user_id: string
        }
        Update: {
          created_at?: string
          file_name?: string | null
          file_size_bytes?: number | null
          id?: string
          import_batch_id?: string | null
          row_count?: number | null
          status?: Database["public"]["Enums"]["import_status_enum"]
          tenant_id?: string
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "csv_import_history_import_batch_id_fkey"
            columns: ["import_batch_id"]
            isOneToOne: false
            referencedRelation: "import_batches"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "csv_import_history_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "csv_import_history_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      dashboard_preferences: {
        Row: {
          created_at: string
          layout_json: Json
          tenant_id: string
          updated_at: string
          user_id: string
        }
        Insert: {
          created_at?: string
          layout_json?: Json
          tenant_id: string
          updated_at?: string
          user_id: string
        }
        Update: {
          created_at?: string
          layout_json?: Json
          tenant_id?: string
          updated_at?: string
          user_id?: string
        }
        Relationships: []
      }
      dashboard_rate_limits: {
        Row: {
          call_count: number
          created_at: string
          id: string
          rpc_name: string
          tenant_id: string
          updated_at: string
          user_id: string
          window_start: string
        }
        Insert: {
          call_count?: number
          created_at?: string
          id?: string
          rpc_name: string
          tenant_id: string
          updated_at?: string
          user_id: string
          window_start?: string
        }
        Update: {
          call_count?: number
          created_at?: string
          id?: string
          rpc_name?: string
          tenant_id?: string
          updated_at?: string
          user_id?: string
          window_start?: string
        }
        Relationships: []
      }
      data_subject_requests: {
        Row: {
          admin_notes: string | null
          completed_at: string | null
          created_at: string
          details: string | null
          id: string
          request_type: string
          status: string
          tenant_id: string
          updated_at: string
          user_id: string
        }
        Insert: {
          admin_notes?: string | null
          completed_at?: string | null
          created_at?: string
          details?: string | null
          id?: string
          request_type: string
          status?: string
          tenant_id: string
          updated_at?: string
          user_id: string
        }
        Update: {
          admin_notes?: string | null
          completed_at?: string | null
          created_at?: string
          details?: string | null
          id?: string
          request_type?: string
          status?: string
          tenant_id?: string
          updated_at?: string
          user_id?: string
        }
        Relationships: []
      }
      data_validation_runs: {
        Row: {
          error_message: string | null
          finished_at: string | null
          id: string
          run_by: string | null
          scope: string
          started_at: string
          status: string
          summary: Json | null
          tenant_id: string
        }
        Insert: {
          error_message?: string | null
          finished_at?: string | null
          id?: string
          run_by?: string | null
          scope?: string
          started_at?: string
          status?: string
          summary?: Json | null
          tenant_id: string
        }
        Update: {
          error_message?: string | null
          finished_at?: string | null
          id?: string
          run_by?: string | null
          scope?: string
          started_at?: string
          status?: string
          summary?: Json | null
          tenant_id?: string
        }
        Relationships: []
      }
      degree_programs: {
        Row: {
          code: string
          created_at: string
          degree_id: string
          description: string | null
          duration_months: number | null
          id: string
          is_active: boolean
          name: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          code: string
          created_at?: string
          degree_id: string
          description?: string | null
          duration_months?: number | null
          id?: string
          is_active?: boolean
          name: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          code?: string
          created_at?: string
          degree_id?: string
          description?: string | null
          duration_months?: number | null
          id?: string
          is_active?: boolean
          name?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "degree_programs_degree_id_fkey"
            columns: ["degree_id"]
            isOneToOne: false
            referencedRelation: "degrees"
            referencedColumns: ["id"]
          },
        ]
      }
      degrees: {
        Row: {
          code: string
          created_at: string
          description: string | null
          id: string
          is_active: boolean
          level: string | null
          name: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          code: string
          created_at?: string
          description?: string | null
          id?: string
          is_active?: boolean
          level?: string | null
          name: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          code?: string
          created_at?: string
          description?: string | null
          id?: string
          is_active?: boolean
          level?: string | null
          name?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: []
      }
      deletion_queue: {
        Row: {
          created_at: string
          error: string | null
          id: string
          processed_at: string | null
          reason: string | null
          status: string
          tenant_id: string
          user_id: string
        }
        Insert: {
          created_at?: string
          error?: string | null
          id?: string
          processed_at?: string | null
          reason?: string | null
          status?: string
          tenant_id: string
          user_id: string
        }
        Update: {
          created_at?: string
          error?: string | null
          id?: string
          processed_at?: string | null
          reason?: string | null
          status?: string
          tenant_id?: string
          user_id?: string
        }
        Relationships: []
      }
      departments: {
        Row: {
          code: string | null
          created_at: string
          id: string
          is_active: boolean
          name: string
          parent_department_id: string | null
          tenant_id: string
          updated_at: string
        }
        Insert: {
          code?: string | null
          created_at?: string
          id?: string
          is_active?: boolean
          name: string
          parent_department_id?: string | null
          tenant_id: string
          updated_at?: string
        }
        Update: {
          code?: string | null
          created_at?: string
          id?: string
          is_active?: boolean
          name?: string
          parent_department_id?: string | null
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "departments_parent_department_id_fkey"
            columns: ["parent_department_id"]
            isOneToOne: false
            referencedRelation: "departments"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "departments_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      directory_audit_logs: {
        Row: {
          action: string
          actor_id: string
          created_at: string
          id: string
          ip_address: unknown
          meta: Json | null
          target_profile_id: string | null
          tenant_id: string
          user_agent: string | null
        }
        Insert: {
          action: string
          actor_id: string
          created_at?: string
          id?: string
          ip_address?: unknown
          meta?: Json | null
          target_profile_id?: string | null
          tenant_id: string
          user_agent?: string | null
        }
        Update: {
          action?: string
          actor_id?: string
          created_at?: string
          id?: string
          ip_address?: unknown
          meta?: Json | null
          target_profile_id?: string | null
          tenant_id?: string
          user_agent?: string | null
        }
        Relationships: []
      }
      dm_messages: {
        Row: {
          content: string
          created_at: string
          dm_thread_id: string
          id: string
          sender_id: string
          sent_at: string
          tenant_id: string
        }
        Insert: {
          content: string
          created_at?: string
          dm_thread_id: string
          id?: string
          sender_id: string
          sent_at?: string
          tenant_id: string
        }
        Update: {
          content?: string
          created_at?: string
          dm_thread_id?: string
          id?: string
          sender_id?: string
          sent_at?: string
          tenant_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "dm_messages_dm_thread_id_fkey"
            columns: ["dm_thread_id"]
            isOneToOne: false
            referencedRelation: "dm_threads"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "dm_messages_sender_id_fkey"
            columns: ["sender_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      dm_participants: {
        Row: {
          created_at: string
          dm_thread_id: string
          id: string
          tenant_id: string
          user_id: string
        }
        Insert: {
          created_at?: string
          dm_thread_id: string
          id?: string
          tenant_id: string
          user_id: string
        }
        Update: {
          created_at?: string
          dm_thread_id?: string
          id?: string
          tenant_id?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "dm_participants_dm_thread_id_fkey"
            columns: ["dm_thread_id"]
            isOneToOne: false
            referencedRelation: "dm_threads"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "dm_participants_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      dm_threads: {
        Row: {
          created_at: string
          created_by: string | null
          id: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          created_by?: string | null
          id?: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          created_by?: string | null
          id?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "dm_threads_created_by_fkey"
            columns: ["created_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "dm_threads_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      education_history: {
        Row: {
          created_at: string
          degree_earned: string | null
          description: string | null
          end_year: number | null
          field_of_study: string | null
          grade: string | null
          id: string
          institution_name: string
          is_current: boolean
          profile_id: string
          start_year: number | null
          tenant_id: string
          updated_at: string
          visibility: string
        }
        Insert: {
          created_at?: string
          degree_earned?: string | null
          description?: string | null
          end_year?: number | null
          field_of_study?: string | null
          grade?: string | null
          id?: string
          institution_name: string
          is_current?: boolean
          profile_id: string
          start_year?: number | null
          tenant_id: string
          updated_at?: string
          visibility?: string
        }
        Update: {
          created_at?: string
          degree_earned?: string | null
          description?: string | null
          end_year?: number | null
          field_of_study?: string | null
          grade?: string | null
          id?: string
          institution_name?: string
          is_current?: boolean
          profile_id?: string
          start_year?: number | null
          tenant_id?: string
          updated_at?: string
          visibility?: string
        }
        Relationships: [
          {
            foreignKeyName: "education_history_profile_id_fkey"
            columns: ["profile_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      email_action_tokens: {
        Row: {
          action_type: string
          created_at: string | null
          created_by: string
          expires_at: string
          id: string
          recipient_email: string
          target_id: string
          target_type: string
          tenant_id: string
          token: string
          used_at: string | null
        }
        Insert: {
          action_type: string
          created_at?: string | null
          created_by: string
          expires_at?: string
          id?: string
          recipient_email: string
          target_id: string
          target_type?: string
          tenant_id: string
          token?: string
          used_at?: string | null
        }
        Update: {
          action_type?: string
          created_at?: string | null
          created_by?: string
          expires_at?: string
          id?: string
          recipient_email?: string
          target_id?: string
          target_type?: string
          tenant_id?: string
          token?: string
          used_at?: string | null
        }
        Relationships: []
      }
      email_consent_audit: {
        Row: {
          consent_type: string
          created_at: string | null
          email: string | null
          id: string
          ip_address: string | null
          new_value: boolean | null
          old_value: boolean | null
          source: string | null
          tenant_id: string
          user_agent: string | null
          user_id: string | null
        }
        Insert: {
          consent_type: string
          created_at?: string | null
          email?: string | null
          id?: string
          ip_address?: string | null
          new_value?: boolean | null
          old_value?: boolean | null
          source?: string | null
          tenant_id: string
          user_agent?: string | null
          user_id?: string | null
        }
        Update: {
          consent_type?: string
          created_at?: string | null
          email?: string | null
          id?: string
          ip_address?: string | null
          new_value?: boolean | null
          old_value?: boolean | null
          source?: string | null
          tenant_id?: string
          user_agent?: string | null
          user_id?: string | null
        }
        Relationships: []
      }
      email_logs: {
        Row: {
          body_preview: string | null
          bounce_reason: string | null
          bounced_at: string | null
          category: string | null
          clicked_at: string | null
          complained_at: string | null
          complaint_feedback: string | null
          cost_usd: number | null
          created_at: string | null
          delivered_at: string | null
          delivery_latency_ms: number | null
          delivery_status: string | null
          error_message: string | null
          esp_message_id: string | null
          id: string
          metadata: Json | null
          opened_at: string | null
          provider: string | null
          provider_message_id: string | null
          provider_response: Json | null
          queue_id: string | null
          recipient_email: string | null
          recipient_user_id: string | null
          sent_at: string | null
          status: string | null
          subject: string
          template_key: string
          tenant_id: string
        }
        Insert: {
          body_preview?: string | null
          bounce_reason?: string | null
          bounced_at?: string | null
          category?: string | null
          clicked_at?: string | null
          complained_at?: string | null
          complaint_feedback?: string | null
          cost_usd?: number | null
          created_at?: string | null
          delivered_at?: string | null
          delivery_latency_ms?: number | null
          delivery_status?: string | null
          error_message?: string | null
          esp_message_id?: string | null
          id?: string
          metadata?: Json | null
          opened_at?: string | null
          provider?: string | null
          provider_message_id?: string | null
          provider_response?: Json | null
          queue_id?: string | null
          recipient_email?: string | null
          recipient_user_id?: string | null
          sent_at?: string | null
          status?: string | null
          subject: string
          template_key: string
          tenant_id: string
        }
        Update: {
          body_preview?: string | null
          bounce_reason?: string | null
          bounced_at?: string | null
          category?: string | null
          clicked_at?: string | null
          complained_at?: string | null
          complaint_feedback?: string | null
          cost_usd?: number | null
          created_at?: string | null
          delivered_at?: string | null
          delivery_latency_ms?: number | null
          delivery_status?: string | null
          error_message?: string | null
          esp_message_id?: string | null
          id?: string
          metadata?: Json | null
          opened_at?: string | null
          provider?: string | null
          provider_message_id?: string | null
          provider_response?: Json | null
          queue_id?: string | null
          recipient_email?: string | null
          recipient_user_id?: string | null
          sent_at?: string | null
          status?: string | null
          subject?: string
          template_key?: string
          tenant_id?: string
        }
        Relationships: []
      }
      email_preferences: {
        Row: {
          created_at: string | null
          email: string | null
          event_updates_enabled: boolean | null
          id: string
          job_alerts_enabled: boolean | null
          marketing_enabled: boolean | null
          mentorship_enabled: boolean | null
          messaging_enabled: boolean | null
          newsletter_enabled: boolean | null
          quiet_hours_enabled: boolean | null
          quiet_hours_end: string | null
          quiet_hours_start: string | null
          tenant_id: string
          timezone: string | null
          transactional_enabled: boolean | null
          updated_at: string | null
          user_id: string
        }
        Insert: {
          created_at?: string | null
          email?: string | null
          event_updates_enabled?: boolean | null
          id?: string
          job_alerts_enabled?: boolean | null
          marketing_enabled?: boolean | null
          mentorship_enabled?: boolean | null
          messaging_enabled?: boolean | null
          newsletter_enabled?: boolean | null
          quiet_hours_enabled?: boolean | null
          quiet_hours_end?: string | null
          quiet_hours_start?: string | null
          tenant_id: string
          timezone?: string | null
          transactional_enabled?: boolean | null
          updated_at?: string | null
          user_id: string
        }
        Update: {
          created_at?: string | null
          email?: string | null
          event_updates_enabled?: boolean | null
          id?: string
          job_alerts_enabled?: boolean | null
          marketing_enabled?: boolean | null
          mentorship_enabled?: boolean | null
          messaging_enabled?: boolean | null
          newsletter_enabled?: boolean | null
          quiet_hours_enabled?: boolean | null
          quiet_hours_end?: string | null
          quiet_hours_start?: string | null
          tenant_id?: string
          timezone?: string | null
          transactional_enabled?: boolean | null
          updated_at?: string | null
          user_id?: string
        }
        Relationships: []
      }
      email_queue: {
        Row: {
          attempts: number | null
          category: string | null
          created_at: string | null
          error_message: string | null
          from_email: string | null
          from_name: string | null
          id: string
          idempotency_key: string | null
          max_retries: number | null
          next_retry_at: string | null
          priority: number | null
          provider_message_id: string | null
          recipient_user_id: string | null
          retry_count: number | null
          scheduled_at: string | null
          sent_at: string | null
          status: string | null
          template_data: Json | null
          template_id: string | null
          template_key: string
          tenant_id: string
          to_email: string | null
          updated_at: string | null
        }
        Insert: {
          attempts?: number | null
          category?: string | null
          created_at?: string | null
          error_message?: string | null
          from_email?: string | null
          from_name?: string | null
          id?: string
          idempotency_key?: string | null
          max_retries?: number | null
          next_retry_at?: string | null
          priority?: number | null
          provider_message_id?: string | null
          recipient_user_id?: string | null
          retry_count?: number | null
          scheduled_at?: string | null
          sent_at?: string | null
          status?: string | null
          template_data?: Json | null
          template_id?: string | null
          template_key: string
          tenant_id: string
          to_email?: string | null
          updated_at?: string | null
        }
        Update: {
          attempts?: number | null
          category?: string | null
          created_at?: string | null
          error_message?: string | null
          from_email?: string | null
          from_name?: string | null
          id?: string
          idempotency_key?: string | null
          max_retries?: number | null
          next_retry_at?: string | null
          priority?: number | null
          provider_message_id?: string | null
          recipient_user_id?: string | null
          retry_count?: number | null
          scheduled_at?: string | null
          sent_at?: string | null
          status?: string | null
          template_data?: Json | null
          template_id?: string | null
          template_key?: string
          tenant_id?: string
          to_email?: string | null
          updated_at?: string | null
        }
        Relationships: []
      }
      email_rate_limits: {
        Row: {
          bucket_key: string
          count: number
          created_at: string | null
          id: string
          tenant_id: string
          updated_at: string | null
          window_end: string
          window_start: string
        }
        Insert: {
          bucket_key: string
          count?: number
          created_at?: string | null
          id?: string
          tenant_id: string
          updated_at?: string | null
          window_end: string
          window_start?: string
        }
        Update: {
          bucket_key?: string
          count?: number
          created_at?: string | null
          id?: string
          tenant_id?: string
          updated_at?: string | null
          window_end?: string
          window_start?: string
        }
        Relationships: []
      }
      email_suppression: {
        Row: {
          category: string | null
          created_at: string | null
          created_by: string | null
          details: Json | null
          email: string
          id: string
          reason: string
          source: string | null
          tenant_id: string
          user_id: string | null
        }
        Insert: {
          category?: string | null
          created_at?: string | null
          created_by?: string | null
          details?: Json | null
          email: string
          id?: string
          reason: string
          source?: string | null
          tenant_id: string
          user_id?: string | null
        }
        Update: {
          category?: string | null
          created_at?: string | null
          created_by?: string | null
          details?: Json | null
          email?: string
          id?: string
          reason?: string
          source?: string | null
          tenant_id?: string
          user_id?: string | null
        }
        Relationships: []
      }
      email_template_versions: {
        Row: {
          body_html: string | null
          body_text: string | null
          created_at: string
          effective_from: string | null
          effective_until: string | null
          email_template_id: string
          id: string
          is_active: boolean
          subject: string
          tenant_id: string
          updated_at: string
          version_number: number
        }
        Insert: {
          body_html?: string | null
          body_text?: string | null
          created_at?: string
          effective_from?: string | null
          effective_until?: string | null
          email_template_id: string
          id?: string
          is_active?: boolean
          subject: string
          tenant_id: string
          updated_at?: string
          version_number: number
        }
        Update: {
          body_html?: string | null
          body_text?: string | null
          created_at?: string
          effective_from?: string | null
          effective_until?: string | null
          email_template_id?: string
          id?: string
          is_active?: boolean
          subject?: string
          tenant_id?: string
          updated_at?: string
          version_number?: number
        }
        Relationships: [
          {
            foreignKeyName: "email_template_versions_email_template_id_fkey"
            columns: ["email_template_id"]
            isOneToOne: false
            referencedRelation: "email_templates"
            referencedColumns: ["id"]
          },
        ]
      }
      email_templates: {
        Row: {
          body_html: string | null
          body_text: string | null
          category: string | null
          created_at: string
          id: string
          is_active: boolean
          name: string
          subject: string
          template_key: string
          tenant_id: string
          updated_at: string
          variables: Json
        }
        Insert: {
          body_html?: string | null
          body_text?: string | null
          category?: string | null
          created_at?: string
          id?: string
          is_active?: boolean
          name: string
          subject: string
          template_key: string
          tenant_id: string
          updated_at?: string
          variables?: Json
        }
        Update: {
          body_html?: string | null
          body_text?: string | null
          category?: string | null
          created_at?: string
          id?: string
          is_active?: boolean
          name?: string
          subject?: string
          template_key?: string
          tenant_id?: string
          updated_at?: string
          variables?: Json
        }
        Relationships: []
      }
      email_webhook_events: {
        Row: {
          created_at: string | null
          event_id: string
          event_type: string
          id: string
          payload: Json
          processed: boolean | null
          processed_at: string | null
          processing_error: string | null
          provider: string | null
          provider_message_id: string | null
          tenant_id: string
        }
        Insert: {
          created_at?: string | null
          event_id: string
          event_type: string
          id?: string
          payload: Json
          processed?: boolean | null
          processed_at?: string | null
          processing_error?: string | null
          provider?: string | null
          provider_message_id?: string | null
          tenant_id: string
        }
        Update: {
          created_at?: string | null
          event_id?: string
          event_type?: string
          id?: string
          payload?: Json
          processed?: boolean | null
          processed_at?: string | null
          processing_error?: string | null
          provider?: string | null
          provider_message_id?: string | null
          tenant_id?: string
        }
        Relationships: []
      }
      employer_pipeline_stages: {
        Row: {
          color: string | null
          created_at: string
          created_by: string | null
          id: string
          is_default: boolean
          name: string
          sort_order: number
          tenant_id: string
          updated_at: string
        }
        Insert: {
          color?: string | null
          created_at?: string
          created_by?: string | null
          id?: string
          is_default?: boolean
          name: string
          sort_order?: number
          tenant_id: string
          updated_at?: string
        }
        Update: {
          color?: string | null
          created_at?: string
          created_by?: string | null
          id?: string
          is_default?: boolean
          name?: string
          sort_order?: number
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "employer_pipeline_stages_created_by_fkey"
            columns: ["created_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "employer_pipeline_stages_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      environment_marker: {
        Row: {
          environment: string
          id: number
          is_production: boolean
          project_name: string
          reset_allowed: boolean
          tenant_id: string
          updated_at: string | null
        }
        Insert: {
          environment: string
          id?: number
          is_production?: boolean
          project_name: string
          reset_allowed?: boolean
          tenant_id: string
          updated_at?: string | null
        }
        Update: {
          environment?: string
          id?: number
          is_production?: boolean
          project_name?: string
          reset_allowed?: boolean
          tenant_id?: string
          updated_at?: string | null
        }
        Relationships: []
      }
      event_attendees: {
        Row: {
          attended_at: string | null
          checked_in_by: string | null
          created_at: string
          event_id: string
          id: string
          status: string
          tenant_id: string
          updated_at: string
          user_id: string
        }
        Insert: {
          attended_at?: string | null
          checked_in_by?: string | null
          created_at?: string
          event_id: string
          id?: string
          status?: string
          tenant_id: string
          updated_at?: string
          user_id: string
        }
        Update: {
          attended_at?: string | null
          checked_in_by?: string | null
          created_at?: string
          event_id?: string
          id?: string
          status?: string
          tenant_id?: string
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "event_attendees_checked_in_by_fkey"
            columns: ["checked_in_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "event_attendees_event_id_fkey"
            columns: ["event_id"]
            isOneToOne: false
            referencedRelation: "events"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "event_attendees_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      event_feedback: {
        Row: {
          comments: string | null
          created_at: string
          event_id: string
          id: string
          is_public: boolean
          rating: number | null
          tenant_id: string
          updated_at: string
          user_id: string
        }
        Insert: {
          comments?: string | null
          created_at?: string
          event_id: string
          id?: string
          is_public?: boolean
          rating?: number | null
          tenant_id: string
          updated_at?: string
          user_id: string
        }
        Update: {
          comments?: string | null
          created_at?: string
          event_id?: string
          id?: string
          is_public?: boolean
          rating?: number | null
          tenant_id?: string
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "event_feedback_event_id_fkey"
            columns: ["event_id"]
            isOneToOne: false
            referencedRelation: "events"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "event_feedback_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      event_groups: {
        Row: {
          created_at: string
          event_id: string
          group_id: string
          id: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          event_id: string
          group_id: string
          id?: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          event_id?: string
          group_id?: string
          id?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "event_groups_event_id_fkey"
            columns: ["event_id"]
            isOneToOne: false
            referencedRelation: "events"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "event_groups_group_id_fkey"
            columns: ["group_id"]
            isOneToOne: false
            referencedRelation: "groups"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "event_groups_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      event_payment_records: {
        Row: {
          amount: number
          created_at: string
          currency: string
          event_id: string
          id: string
          paid_at: string | null
          status: string
          tenant_id: string
          transaction_ref: string | null
          updated_at: string
          user_id: string
        }
        Insert: {
          amount: number
          created_at?: string
          currency?: string
          event_id: string
          id?: string
          paid_at?: string | null
          status?: string
          tenant_id: string
          transaction_ref?: string | null
          updated_at?: string
          user_id: string
        }
        Update: {
          amount?: number
          created_at?: string
          currency?: string
          event_id?: string
          id?: string
          paid_at?: string | null
          status?: string
          tenant_id?: string
          transaction_ref?: string | null
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "event_payment_records_event_id_fkey"
            columns: ["event_id"]
            isOneToOne: false
            referencedRelation: "events"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "event_payment_records_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      event_payment_settings: {
        Row: {
          created_at: string
          event_id: string | null
          id: string
          is_active: boolean
          payment_provider: string
          settings: Json
          tenant_id: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          event_id?: string | null
          id?: string
          is_active?: boolean
          payment_provider?: string
          settings?: Json
          tenant_id: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          event_id?: string | null
          id?: string
          is_active?: boolean
          payment_provider?: string
          settings?: Json
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "event_payment_settings_event_id_fkey"
            columns: ["event_id"]
            isOneToOne: false
            referencedRelation: "events"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "event_payment_settings_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      event_rsvps: {
        Row: {
          attendance_status: string
          created_at: string
          event_id: string
          id: string
          tenant_id: string
          updated_at: string
          user_id: string
          wants_to_volunteer: boolean
        }
        Insert: {
          attendance_status?: string
          created_at?: string
          event_id: string
          id?: string
          tenant_id: string
          updated_at?: string
          user_id: string
          wants_to_volunteer?: boolean
        }
        Update: {
          attendance_status?: string
          created_at?: string
          event_id?: string
          id?: string
          tenant_id?: string
          updated_at?: string
          user_id?: string
          wants_to_volunteer?: boolean
        }
        Relationships: [
          {
            foreignKeyName: "event_rsvps_event_id_fkey"
            columns: ["event_id"]
            isOneToOne: false
            referencedRelation: "events"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "event_rsvps_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      events: {
        Row: {
          additional_info: string | null
          agenda: Json | null
          allow_volunteering: boolean
          allow_waitlist: boolean
          amenities: string[] | null
          approval_status: string
          category: string
          cost: string | null
          created_at: string
          created_by: string
          description: string | null
          end_at: string | null
          end_date: string
          event_type: string
          featured_image_path: string | null
          featured_image_url: string | null
          gallery: string[] | null
          group_id: string | null
          has_cost: boolean
          id: string
          is_approved: boolean
          is_featured: boolean
          is_public: boolean
          is_published: boolean
          is_rejected: boolean
          is_virtual: boolean
          location: string | null
          long_description: string | null
          max_attendees: number | null
          metadata: Json
          organizer_id: string | null
          price: number | null
          price_type: string | null
          registration_deadline: string | null
          registration_required: boolean
          registration_url: string | null
          rejection_reason: string | null
          requirements: string[] | null
          requires_approval: boolean
          reviewed_at: string | null
          reviewed_by: string | null
          short_description: string | null
          sponsor_info: string | null
          sponsors: string | null
          start_at: string | null
          start_date: string
          status: string
          tags: string[] | null
          tenant_id: string
          title: string
          updated_at: string
          updated_by: string | null
          venue: string | null
          virtual_link: string | null
          virtual_meeting_link: string | null
          visibility: string
        }
        Insert: {
          additional_info?: string | null
          agenda?: Json | null
          allow_volunteering?: boolean
          allow_waitlist?: boolean
          amenities?: string[] | null
          approval_status?: string
          category?: string
          cost?: string | null
          created_at?: string
          created_by: string
          description?: string | null
          end_at?: string | null
          end_date: string
          event_type?: string
          featured_image_path?: string | null
          featured_image_url?: string | null
          gallery?: string[] | null
          group_id?: string | null
          has_cost?: boolean
          id?: string
          is_approved?: boolean
          is_featured?: boolean
          is_public?: boolean
          is_published?: boolean
          is_rejected?: boolean
          is_virtual?: boolean
          location?: string | null
          long_description?: string | null
          max_attendees?: number | null
          metadata?: Json
          organizer_id?: string | null
          price?: number | null
          price_type?: string | null
          registration_deadline?: string | null
          registration_required?: boolean
          registration_url?: string | null
          rejection_reason?: string | null
          requirements?: string[] | null
          requires_approval?: boolean
          reviewed_at?: string | null
          reviewed_by?: string | null
          short_description?: string | null
          sponsor_info?: string | null
          sponsors?: string | null
          start_at?: string | null
          start_date: string
          status?: string
          tags?: string[] | null
          tenant_id: string
          title: string
          updated_at?: string
          updated_by?: string | null
          venue?: string | null
          virtual_link?: string | null
          virtual_meeting_link?: string | null
          visibility?: string
        }
        Update: {
          additional_info?: string | null
          agenda?: Json | null
          allow_volunteering?: boolean
          allow_waitlist?: boolean
          amenities?: string[] | null
          approval_status?: string
          category?: string
          cost?: string | null
          created_at?: string
          created_by?: string
          description?: string | null
          end_at?: string | null
          end_date?: string
          event_type?: string
          featured_image_path?: string | null
          featured_image_url?: string | null
          gallery?: string[] | null
          group_id?: string | null
          has_cost?: boolean
          id?: string
          is_approved?: boolean
          is_featured?: boolean
          is_public?: boolean
          is_published?: boolean
          is_rejected?: boolean
          is_virtual?: boolean
          location?: string | null
          long_description?: string | null
          max_attendees?: number | null
          metadata?: Json
          organizer_id?: string | null
          price?: number | null
          price_type?: string | null
          registration_deadline?: string | null
          registration_required?: boolean
          registration_url?: string | null
          rejection_reason?: string | null
          requirements?: string[] | null
          requires_approval?: boolean
          reviewed_at?: string | null
          reviewed_by?: string | null
          short_description?: string | null
          sponsor_info?: string | null
          sponsors?: string | null
          start_at?: string | null
          start_date?: string
          status?: string
          tags?: string[] | null
          tenant_id?: string
          title?: string
          updated_at?: string
          updated_by?: string | null
          venue?: string | null
          virtual_link?: string | null
          virtual_meeting_link?: string | null
          visibility?: string
        }
        Relationships: [
          {
            foreignKeyName: "events_created_by_fkey"
            columns: ["created_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "events_group_id_fkey"
            columns: ["group_id"]
            isOneToOne: false
            referencedRelation: "groups"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "events_organizer_id_fkey"
            columns: ["organizer_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "events_reviewed_by_fkey"
            columns: ["reviewed_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "events_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "events_updated_by_fkey"
            columns: ["updated_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      export_audit_logs: {
        Row: {
          action: string
          actor_id: string
          actor_role: string
          approval_status: string
          approved_at: string | null
          approved_by: string | null
          created_at: string
          estimated_row_count: number | null
          expires_at: string | null
          export_scope: string
          file_path: string | null
          filters: Json | null
          id: string
          metadata: Json | null
          module: string
          reason: string | null
          tenant_id: string
        }
        Insert: {
          action: string
          actor_id: string
          actor_role: string
          approval_status?: string
          approved_at?: string | null
          approved_by?: string | null
          created_at?: string
          estimated_row_count?: number | null
          expires_at?: string | null
          export_scope: string
          file_path?: string | null
          filters?: Json | null
          id?: string
          metadata?: Json | null
          module: string
          reason?: string | null
          tenant_id: string
        }
        Update: {
          action?: string
          actor_id?: string
          actor_role?: string
          approval_status?: string
          approved_at?: string | null
          approved_by?: string | null
          created_at?: string
          estimated_row_count?: number | null
          expires_at?: string | null
          export_scope?: string
          file_path?: string | null
          filters?: Json | null
          id?: string
          metadata?: Json | null
          module?: string
          reason?: string | null
          tenant_id?: string
        }
        Relationships: []
      }
      export_requests: {
        Row: {
          approved_at: string | null
          approved_by: string | null
          created_at: string
          estimated_row_count: number | null
          executed_at: string | null
          expires_at: string | null
          file_path: string | null
          filters: Json | null
          id: string
          module: string
          reason: string
          requester_id: string
          requester_role: string
          scope: string
          sensitive_fields_included: string[] | null
          status: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          approved_at?: string | null
          approved_by?: string | null
          created_at?: string
          estimated_row_count?: number | null
          executed_at?: string | null
          expires_at?: string | null
          file_path?: string | null
          filters?: Json | null
          id?: string
          module: string
          reason: string
          requester_id: string
          requester_role: string
          scope: string
          sensitive_fields_included?: string[] | null
          status?: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          approved_at?: string | null
          approved_by?: string | null
          created_at?: string
          estimated_row_count?: number | null
          executed_at?: string | null
          expires_at?: string | null
          file_path?: string | null
          filters?: Json | null
          id?: string
          module?: string
          reason?: string
          requester_id?: string
          requester_role?: string
          scope?: string
          sensitive_fields_included?: string[] | null
          status?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: []
      }
      feature_access_audit: {
        Row: {
          action: string
          created_at: string
          feature_key: string
          granted: boolean
          id: string
          metadata: Json
          reason: string | null
          tenant_id: string
          user_id: string
        }
        Insert: {
          action?: string
          created_at?: string
          feature_key: string
          granted: boolean
          id?: string
          metadata?: Json
          reason?: string | null
          tenant_id: string
          user_id: string
        }
        Update: {
          action?: string
          created_at?: string
          feature_key?: string
          granted?: boolean
          id?: string
          metadata?: Json
          reason?: string | null
          tenant_id?: string
          user_id?: string
        }
        Relationships: []
      }
      feature_catalog: {
        Row: {
          created_at: string
          description: string | null
          display_name: string
          feature_key: string
          id: string
          is_active: boolean
          tenant_id: string
        }
        Insert: {
          created_at?: string
          description?: string | null
          display_name: string
          feature_key: string
          id?: string
          is_active?: boolean
          tenant_id: string
        }
        Update: {
          created_at?: string
          description?: string | null
          display_name?: string
          feature_key?: string
          id?: string
          is_active?: boolean
          tenant_id?: string
        }
        Relationships: []
      }
      feature_dependencies: {
        Row: {
          child_feature_id: string
          created_at: string
          id: string
          is_required: boolean
          parent_feature_id: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          child_feature_id: string
          created_at?: string
          id?: string
          is_required?: boolean
          parent_feature_id: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          child_feature_id?: string
          created_at?: string
          id?: string
          is_required?: boolean
          parent_feature_id?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "feature_dependencies_child_feature_id_fkey"
            columns: ["child_feature_id"]
            isOneToOne: false
            referencedRelation: "feature_catalog"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "feature_dependencies_parent_feature_id_fkey"
            columns: ["parent_feature_id"]
            isOneToOne: false
            referencedRelation: "feature_catalog"
            referencedColumns: ["id"]
          },
        ]
      }
      feature_flags: {
        Row: {
          created_at: string
          enabled: boolean
          key: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          enabled?: boolean
          key: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          enabled?: boolean
          key?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: []
      }
      feature_permission_requirements: {
        Row: {
          action: string
          created_at: string
          feature_id: string
          id: string
          permission_id: string
        }
        Insert: {
          action?: string
          created_at?: string
          feature_id: string
          id?: string
          permission_id: string
        }
        Update: {
          action?: string
          created_at?: string
          feature_id?: string
          id?: string
          permission_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "feature_permission_requirements_feature_id_fkey"
            columns: ["feature_id"]
            isOneToOne: false
            referencedRelation: "feature_catalog"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "feature_permission_requirements_permission_id_fkey"
            columns: ["permission_id"]
            isOneToOne: false
            referencedRelation: "permission_catalog"
            referencedColumns: ["id"]
          },
        ]
      }
      feature_role_permissions: {
        Row: {
          created_at: string
          feature_key: string
          id: string
          permission_key: string
          role: string
          tenant_id: string
        }
        Insert: {
          created_at?: string
          feature_key: string
          id?: string
          permission_key: string
          role: string
          tenant_id: string
        }
        Update: {
          created_at?: string
          feature_key?: string
          id?: string
          permission_key?: string
          role?: string
          tenant_id?: string
        }
        Relationships: []
      }
      group_audit_log: {
        Row: {
          action: string
          actor_id: string
          created_at: string
          details: Json | null
          group_id: string | null
          id: string
          tenant_id: string
        }
        Insert: {
          action: string
          actor_id: string
          created_at?: string
          details?: Json | null
          group_id?: string | null
          id?: string
          tenant_id: string
        }
        Update: {
          action?: string
          actor_id?: string
          created_at?: string
          details?: Json | null
          group_id?: string | null
          id?: string
          tenant_id?: string
        }
        Relationships: []
      }
      group_campaigns: {
        Row: {
          allow_anonymous: boolean | null
          compliance_disclaimer: string | null
          created_at: string | null
          created_by: string
          currency: string
          description: string | null
          ends_at: string | null
          goal_amount: number | null
          group_id: string
          id: string
          review_notes: string | null
          reviewed_at: string | null
          reviewed_by: string | null
          starts_at: string | null
          status: Database["public"]["Enums"]["campaign_status"] | null
          tenant_id: string
          title: string
          updated_at: string | null
        }
        Insert: {
          allow_anonymous?: boolean | null
          compliance_disclaimer?: string | null
          created_at?: string | null
          created_by: string
          currency?: string
          description?: string | null
          ends_at?: string | null
          goal_amount?: number | null
          group_id: string
          id?: string
          review_notes?: string | null
          reviewed_at?: string | null
          reviewed_by?: string | null
          starts_at?: string | null
          status?: Database["public"]["Enums"]["campaign_status"] | null
          tenant_id: string
          title: string
          updated_at?: string | null
        }
        Update: {
          allow_anonymous?: boolean | null
          compliance_disclaimer?: string | null
          created_at?: string | null
          created_by?: string
          currency?: string
          description?: string | null
          ends_at?: string | null
          goal_amount?: number | null
          group_id?: string
          id?: string
          review_notes?: string | null
          reviewed_at?: string | null
          reviewed_by?: string | null
          starts_at?: string | null
          status?: Database["public"]["Enums"]["campaign_status"] | null
          tenant_id?: string
          title?: string
          updated_at?: string | null
        }
        Relationships: []
      }
      group_comments: {
        Row: {
          author_id: string
          content: string
          created_at: string
          edited_at: string | null
          id: string
          is_edited: boolean
          parent_comment_id: string | null
          post_id: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          author_id: string
          content: string
          created_at?: string
          edited_at?: string | null
          id?: string
          is_edited?: boolean
          parent_comment_id?: string | null
          post_id: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          author_id?: string
          content?: string
          created_at?: string
          edited_at?: string | null
          id?: string
          is_edited?: boolean
          parent_comment_id?: string | null
          post_id?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "group_comments_author_id_fkey"
            columns: ["author_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "group_comments_parent_comment_id_fkey"
            columns: ["parent_comment_id"]
            isOneToOne: false
            referencedRelation: "group_comments"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "group_comments_post_id_fkey"
            columns: ["post_id"]
            isOneToOne: false
            referencedRelation: "group_posts"
            referencedColumns: ["id"]
          },
        ]
      }
      group_document_pins: {
        Row: {
          document_id: string
          group_id: string
          pinned_at: string
          pinned_by: string | null
          tenant_id: string
        }
        Insert: {
          document_id: string
          group_id: string
          pinned_at?: string
          pinned_by?: string | null
          tenant_id: string
        }
        Update: {
          document_id?: string
          group_id?: string
          pinned_at?: string
          pinned_by?: string | null
          tenant_id?: string
        }
        Relationships: []
      }
      group_documents: {
        Row: {
          created_at: string
          created_by: string | null
          file_name: string
          file_size: number | null
          file_type: string | null
          file_url: string
          group_id: string
          id: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          created_by?: string | null
          file_name: string
          file_size?: number | null
          file_type?: string | null
          file_url: string
          group_id: string
          id?: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          created_by?: string | null
          file_name?: string
          file_size?: number | null
          file_type?: string | null
          file_url?: string
          group_id?: string
          id?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "group_documents_created_by_fkey"
            columns: ["created_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "group_documents_group_id_fkey"
            columns: ["group_id"]
            isOneToOne: false
            referencedRelation: "groups"
            referencedColumns: ["id"]
          },
        ]
      }
      group_invitations: {
        Row: {
          created_at: string
          email: string
          group_id: string
          id: string
          invited_by: string
          role: string
          status: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          email: string
          group_id: string
          id?: string
          invited_by: string
          role?: string
          status?: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          email?: string
          group_id?: string
          id?: string
          invited_by?: string
          role?: string
          status?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "group_invitations_group_id_fkey"
            columns: ["group_id"]
            isOneToOne: false
            referencedRelation: "groups"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "group_invitations_invited_by_fkey"
            columns: ["invited_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      group_members: {
        Row: {
          created_at: string
          group_id: string
          invitation_email_sent_at: string | null
          invitation_expires_at: string | null
          invitation_token: string | null
          joined_at: string
          role: string
          status: string
          tenant_id: string
          updated_at: string
          user_id: string
        }
        Insert: {
          created_at?: string
          group_id: string
          invitation_email_sent_at?: string | null
          invitation_expires_at?: string | null
          invitation_token?: string | null
          joined_at?: string
          role?: string
          status?: string
          tenant_id: string
          updated_at?: string
          user_id: string
        }
        Update: {
          created_at?: string
          group_id?: string
          invitation_email_sent_at?: string | null
          invitation_expires_at?: string | null
          invitation_token?: string | null
          joined_at?: string
          role?: string
          status?: string
          tenant_id?: string
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "group_members_group_id_fkey"
            columns: ["group_id"]
            isOneToOne: false
            referencedRelation: "groups"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "group_members_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      group_membership_audit: {
        Row: {
          action: string
          actor_user_id: string
          created_at: string
          group_id: string
          id: string
          new_role: string | null
          old_role: string | null
          target_user_id: string
          tenant_id: string
        }
        Insert: {
          action: string
          actor_user_id: string
          created_at?: string
          group_id: string
          id?: string
          new_role?: string | null
          old_role?: string | null
          target_user_id: string
          tenant_id: string
        }
        Update: {
          action?: string
          actor_user_id?: string
          created_at?: string
          group_id?: string
          id?: string
          new_role?: string | null
          old_role?: string | null
          target_user_id?: string
          tenant_id?: string
        }
        Relationships: []
      }
      group_memberships: {
        Row: {
          approved_by: string | null
          created_at: string
          group_id: string
          id: string
          requested_at: string
          role: string
          status: string
          tenant_id: string
          updated_at: string
          user_id: string
        }
        Insert: {
          approved_by?: string | null
          created_at?: string
          group_id: string
          id?: string
          requested_at?: string
          role?: string
          status?: string
          tenant_id: string
          updated_at?: string
          user_id: string
        }
        Update: {
          approved_by?: string | null
          created_at?: string
          group_id?: string
          id?: string
          requested_at?: string
          role?: string
          status?: string
          tenant_id?: string
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "group_memberships_approved_by_fkey"
            columns: ["approved_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "group_memberships_group_id_fkey"
            columns: ["group_id"]
            isOneToOne: false
            referencedRelation: "groups"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "group_memberships_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      group_poll_options: {
        Row: {
          created_at: string
          id: string
          option_text: string
          poll_id: string
          position: number
          sort_order: number
          tenant_id: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          id?: string
          option_text: string
          poll_id: string
          position?: number
          sort_order?: number
          tenant_id: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          id?: string
          option_text?: string
          poll_id?: string
          position?: number
          sort_order?: number
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "group_poll_options_poll_id_fkey"
            columns: ["poll_id"]
            isOneToOne: false
            referencedRelation: "group_polls"
            referencedColumns: ["id"]
          },
        ]
      }
      group_poll_votes: {
        Row: {
          created_at: string
          id: string
          option_id: string
          poll_id: string | null
          tenant_id: string
          updated_at: string
          user_id: string
          voter_id: string | null
        }
        Insert: {
          created_at?: string
          id?: string
          option_id: string
          poll_id?: string | null
          tenant_id: string
          updated_at?: string
          user_id: string
          voter_id?: string | null
        }
        Update: {
          created_at?: string
          id?: string
          option_id?: string
          poll_id?: string | null
          tenant_id?: string
          updated_at?: string
          user_id?: string
          voter_id?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "group_poll_votes_option_id_fkey"
            columns: ["option_id"]
            isOneToOne: false
            referencedRelation: "group_poll_options"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "group_poll_votes_poll_id_fkey"
            columns: ["poll_id"]
            isOneToOne: false
            referencedRelation: "group_polls"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "group_poll_votes_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "group_poll_votes_voter_id_fkey"
            columns: ["voter_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      group_polls: {
        Row: {
          author_id: string
          closes_at: string | null
          created_at: string
          created_by: string | null
          description: string | null
          ends_at: string | null
          group_id: string
          id: string
          is_closed: boolean
          is_multiple_choice: boolean
          question: string
          status: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          author_id: string
          closes_at?: string | null
          created_at?: string
          created_by?: string | null
          description?: string | null
          ends_at?: string | null
          group_id: string
          id?: string
          is_closed?: boolean
          is_multiple_choice?: boolean
          question: string
          status?: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          author_id?: string
          closes_at?: string | null
          created_at?: string
          created_by?: string | null
          description?: string | null
          ends_at?: string | null
          group_id?: string
          id?: string
          is_closed?: boolean
          is_multiple_choice?: boolean
          question?: string
          status?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "group_polls_author_id_fkey"
            columns: ["author_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "group_polls_created_by_fkey"
            columns: ["created_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "group_polls_group_id_fkey"
            columns: ["group_id"]
            isOneToOne: false
            referencedRelation: "groups"
            referencedColumns: ["id"]
          },
        ]
      }
      group_post_reactions: {
        Row: {
          created_at: string
          id: string
          post_id: string
          reaction: string
          tenant_id: string
          updated_at: string
          user_id: string
        }
        Insert: {
          created_at?: string
          id?: string
          post_id: string
          reaction: string
          tenant_id: string
          updated_at?: string
          user_id: string
        }
        Update: {
          created_at?: string
          id?: string
          post_id?: string
          reaction?: string
          tenant_id?: string
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "group_post_reactions_post_id_fkey"
            columns: ["post_id"]
            isOneToOne: false
            referencedRelation: "group_posts"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "group_post_reactions_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      group_post_reports: {
        Row: {
          created_at: string
          id: string
          post_id: string
          reason: string | null
          reporter_id: string
          status: string
          tenant_id: string
        }
        Insert: {
          created_at?: string
          id?: string
          post_id: string
          reason?: string | null
          reporter_id: string
          status?: string
          tenant_id: string
        }
        Update: {
          created_at?: string
          id?: string
          post_id?: string
          reason?: string | null
          reporter_id?: string
          status?: string
          tenant_id?: string
        }
        Relationships: []
      }
      group_posts: {
        Row: {
          author_id: string
          content: string | null
          created_at: string
          group_id: string
          has_image: boolean
          id: string
          image_url: string | null
          is_pinned: boolean
          parent_post_id: string | null
          status: string
          tenant_id: string
          title: string
          updated_at: string
          user_id: string | null
          visibility: string
        }
        Insert: {
          author_id: string
          content?: string | null
          created_at?: string
          group_id: string
          has_image?: boolean
          id?: string
          image_url?: string | null
          is_pinned?: boolean
          parent_post_id?: string | null
          status?: string
          tenant_id: string
          title?: string
          updated_at?: string
          user_id?: string | null
          visibility?: string
        }
        Update: {
          author_id?: string
          content?: string | null
          created_at?: string
          group_id?: string
          has_image?: boolean
          id?: string
          image_url?: string | null
          is_pinned?: boolean
          parent_post_id?: string | null
          status?: string
          tenant_id?: string
          title?: string
          updated_at?: string
          user_id?: string | null
          visibility?: string
        }
        Relationships: [
          {
            foreignKeyName: "group_posts_author_id_fkey"
            columns: ["author_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "group_posts_group_id_fkey"
            columns: ["group_id"]
            isOneToOne: false
            referencedRelation: "groups"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "group_posts_parent_post_id_fkey"
            columns: ["parent_post_id"]
            isOneToOne: false
            referencedRelation: "group_posts"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "group_posts_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      group_rate_limits: {
        Row: {
          action_type: string
          count: number
          id: string
          tenant_id: string
          user_id: string
          window_start: string
        }
        Insert: {
          action_type: string
          count?: number
          id?: string
          tenant_id: string
          user_id: string
          window_start?: string
        }
        Update: {
          action_type?: string
          count?: number
          id?: string
          tenant_id?: string
          user_id?: string
          window_start?: string
        }
        Relationships: []
      }
      group_resources: {
        Row: {
          created_at: string
          created_by: string | null
          description: string | null
          download_count: number
          file_size: number | null
          file_url: string | null
          group_id: string
          id: string
          is_pinned: boolean
          mime_type: string | null
          pin_order: number
          resource_type: string
          resource_url: string | null
          storage_bucket: string
          storage_path: string | null
          tenant_id: string
          title: string
          updated_at: string
          uploaded_by: string | null
          url: string | null
          visibility: string
        }
        Insert: {
          created_at?: string
          created_by?: string | null
          description?: string | null
          download_count?: number
          file_size?: number | null
          file_url?: string | null
          group_id: string
          id?: string
          is_pinned?: boolean
          mime_type?: string | null
          pin_order?: number
          resource_type?: string
          resource_url?: string | null
          storage_bucket?: string
          storage_path?: string | null
          tenant_id: string
          title: string
          updated_at?: string
          uploaded_by?: string | null
          url?: string | null
          visibility?: string
        }
        Update: {
          created_at?: string
          created_by?: string | null
          description?: string | null
          download_count?: number
          file_size?: number | null
          file_url?: string | null
          group_id?: string
          id?: string
          is_pinned?: boolean
          mime_type?: string | null
          pin_order?: number
          resource_type?: string
          resource_url?: string | null
          storage_bucket?: string
          storage_path?: string | null
          tenant_id?: string
          title?: string
          updated_at?: string
          uploaded_by?: string | null
          url?: string | null
          visibility?: string
        }
        Relationships: [
          {
            foreignKeyName: "group_resources_created_by_fkey"
            columns: ["created_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "group_resources_group_id_fkey"
            columns: ["group_id"]
            isOneToOne: false
            referencedRelation: "groups"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "group_resources_uploaded_by_fkey"
            columns: ["uploaded_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      groups: {
        Row: {
          alumni_only: boolean
          approval_status: string
          approved_by: string | null
          archived_at: string | null
          category: string | null
          created_at: string
          created_by: string
          description: string | null
          group_avatar_url: string | null
          id: string
          is_admin_only_posts: boolean
          is_approved: boolean
          is_archived: boolean
          is_private: boolean
          is_rejected: boolean
          metadata: Json
          name: string
          rejection_reason: string | null
          tags: string[] | null
          tenant_id: string
          updated_at: string
          visibility: string
        }
        Insert: {
          alumni_only?: boolean
          approval_status?: string
          approved_by?: string | null
          archived_at?: string | null
          category?: string | null
          created_at?: string
          created_by: string
          description?: string | null
          group_avatar_url?: string | null
          id?: string
          is_admin_only_posts?: boolean
          is_approved?: boolean
          is_archived?: boolean
          is_private?: boolean
          is_rejected?: boolean
          metadata?: Json
          name: string
          rejection_reason?: string | null
          tags?: string[] | null
          tenant_id: string
          updated_at?: string
          visibility?: string
        }
        Update: {
          alumni_only?: boolean
          approval_status?: string
          approved_by?: string | null
          archived_at?: string | null
          category?: string | null
          created_at?: string
          created_by?: string
          description?: string | null
          group_avatar_url?: string | null
          id?: string
          is_admin_only_posts?: boolean
          is_approved?: boolean
          is_archived?: boolean
          is_private?: boolean
          is_rejected?: boolean
          metadata?: Json
          name?: string
          rejection_reason?: string | null
          tags?: string[] | null
          tenant_id?: string
          updated_at?: string
          visibility?: string
        }
        Relationships: [
          {
            foreignKeyName: "groups_approved_by_fkey"
            columns: ["approved_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "groups_created_by_fkey"
            columns: ["created_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "groups_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      import_batch_rows: {
        Row: {
          created_at: string
          error_messages: string[]
          id: string
          import_batch_id: string
          normalized_data: Json | null
          raw_data: Json
          row_number: number
          status: Database["public"]["Enums"]["import_status_enum"]
          updated_at: string
        }
        Insert: {
          created_at?: string
          error_messages?: string[]
          id?: string
          import_batch_id: string
          normalized_data?: Json | null
          raw_data?: Json
          row_number: number
          status?: Database["public"]["Enums"]["import_status_enum"]
          updated_at?: string
        }
        Update: {
          created_at?: string
          error_messages?: string[]
          id?: string
          import_batch_id?: string
          normalized_data?: Json | null
          raw_data?: Json
          row_number?: number
          status?: Database["public"]["Enums"]["import_status_enum"]
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "import_batch_rows_import_batch_id_fkey"
            columns: ["import_batch_id"]
            isOneToOne: false
            referencedRelation: "import_batches"
            referencedColumns: ["id"]
          },
        ]
      }
      import_batches: {
        Row: {
          completed_at: string | null
          created_at: string
          error_count: number
          file_url: string | null
          id: string
          initiated_by: string | null
          metadata: Json
          module_key: string
          original_filename: string | null
          processed_count: number
          row_count: number | null
          source: string
          started_at: string | null
          status: Database["public"]["Enums"]["import_status_enum"]
          success_count: number
          tenant_id: string
          updated_at: string
        }
        Insert: {
          completed_at?: string | null
          created_at?: string
          error_count?: number
          file_url?: string | null
          id?: string
          initiated_by?: string | null
          metadata?: Json
          module_key: string
          original_filename?: string | null
          processed_count?: number
          row_count?: number | null
          source: string
          started_at?: string | null
          status?: Database["public"]["Enums"]["import_status_enum"]
          success_count?: number
          tenant_id: string
          updated_at?: string
        }
        Update: {
          completed_at?: string | null
          created_at?: string
          error_count?: number
          file_url?: string | null
          id?: string
          initiated_by?: string | null
          metadata?: Json
          module_key?: string
          original_filename?: string | null
          processed_count?: number
          row_count?: number | null
          source?: string
          started_at?: string | null
          status?: Database["public"]["Enums"]["import_status_enum"]
          success_count?: number
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "import_batches_initiated_by_fkey"
            columns: ["initiated_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "import_batches_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      invitations: {
        Row: {
          accepted_at: string | null
          accepted_by: string | null
          created_at: string
          email: string
          expires_at: string
          id: string
          invited_by: string
          revoked_at: string | null
          revoked_by: string | null
          status: string
          tenant_id: string
          tenant_role: Database["public"]["Enums"]["tenant_role_enum"]
          token_hash: string
        }
        Insert: {
          accepted_at?: string | null
          accepted_by?: string | null
          created_at?: string
          email: string
          expires_at: string
          id?: string
          invited_by: string
          revoked_at?: string | null
          revoked_by?: string | null
          status?: string
          tenant_id: string
          tenant_role?: Database["public"]["Enums"]["tenant_role_enum"]
          token_hash: string
        }
        Update: {
          accepted_at?: string | null
          accepted_by?: string | null
          created_at?: string
          email?: string
          expires_at?: string
          id?: string
          invited_by?: string
          revoked_at?: string | null
          revoked_by?: string | null
          status?: string
          tenant_id?: string
          tenant_role?: Database["public"]["Enums"]["tenant_role_enum"]
          token_hash?: string
        }
        Relationships: [
          {
            foreignKeyName: "invitations_accepted_by_fkey"
            columns: ["accepted_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "invitations_invited_by_fkey"
            columns: ["invited_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "invitations_revoked_by_fkey"
            columns: ["revoked_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "invitations_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      ip_rate_limits: {
        Row: {
          blocked_until: string | null
          endpoint: string
          id: string
          ip_address: string
          request_count: number
          tenant_id: string
          window_start: string
        }
        Insert: {
          blocked_until?: string | null
          endpoint: string
          id?: string
          ip_address: string
          request_count?: number
          tenant_id: string
          window_start?: string
        }
        Update: {
          blocked_until?: string | null
          endpoint?: string
          id?: string
          ip_address?: string
          request_count?: number
          tenant_id?: string
          window_start?: string
        }
        Relationships: []
      }
      job_alert_matches: {
        Row: {
          created_at: string
          id: string
          job_alert_id: string
          job_id: string
          notified_at: string | null
          tenant_id: string
        }
        Insert: {
          created_at?: string
          id?: string
          job_alert_id: string
          job_id: string
          notified_at?: string | null
          tenant_id: string
        }
        Update: {
          created_at?: string
          id?: string
          job_alert_id?: string
          job_id?: string
          notified_at?: string | null
          tenant_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "job_alert_matches_job_alert_id_fkey"
            columns: ["job_alert_id"]
            isOneToOne: false
            referencedRelation: "job_alerts"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "job_alert_matches_job_id_fkey"
            columns: ["job_id"]
            isOneToOne: false
            referencedRelation: "jobs"
            referencedColumns: ["id"]
          },
        ]
      }
      job_alerts: {
        Row: {
          created_at: string
          criteria: Json
          frequency: string
          id: string
          is_active: boolean
          name: string | null
          student_placement_profile_id: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          criteria?: Json
          frequency?: string
          id?: string
          is_active?: boolean
          name?: string | null
          student_placement_profile_id: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          criteria?: Json
          frequency?: string
          id?: string
          is_active?: boolean
          name?: string | null
          student_placement_profile_id?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "job_alerts_student_placement_profile_id_fkey"
            columns: ["student_placement_profile_id"]
            isOneToOne: false
            referencedRelation: "student_placement_profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      job_application_audit: {
        Row: {
          actor_id: string
          actor_role: string
          applicant_id: string
          application_id: string
          created_at: string
          id: string
          job_id: string
          metadata: Json | null
          new_status: string
          old_status: string | null
          reason: string | null
          source: string
          tenant_id: string
        }
        Insert: {
          actor_id: string
          actor_role: string
          applicant_id: string
          application_id: string
          created_at?: string
          id?: string
          job_id: string
          metadata?: Json | null
          new_status: string
          old_status?: string | null
          reason?: string | null
          source: string
          tenant_id: string
        }
        Update: {
          actor_id?: string
          actor_role?: string
          applicant_id?: string
          application_id?: string
          created_at?: string
          id?: string
          job_id?: string
          metadata?: Json | null
          new_status?: string
          old_status?: string | null
          reason?: string | null
          source?: string
          tenant_id?: string
        }
        Relationships: []
      }
      job_applications: {
        Row: {
          applied_at: string
          cover_letter: string | null
          created_at: string
          current_stage_id: string | null
          id: string
          job_id: string
          resume_url: string | null
          source: string | null
          status: string
          tenant_id: string
          updated_at: string
          user_id: string
        }
        Insert: {
          applied_at?: string
          cover_letter?: string | null
          created_at?: string
          current_stage_id?: string | null
          id?: string
          job_id: string
          resume_url?: string | null
          source?: string | null
          status?: string
          tenant_id: string
          updated_at?: string
          user_id: string
        }
        Update: {
          applied_at?: string
          cover_letter?: string | null
          created_at?: string
          current_stage_id?: string | null
          id?: string
          job_id?: string
          resume_url?: string | null
          source?: string | null
          status?: string
          tenant_id?: string
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "job_applications_current_stage_id_fkey"
            columns: ["current_stage_id"]
            isOneToOne: false
            referencedRelation: "employer_pipeline_stages"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "job_applications_job_id_fkey"
            columns: ["job_id"]
            isOneToOne: false
            referencedRelation: "jobs"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "job_applications_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      job_bookmarks: {
        Row: {
          created_at: string
          id: string
          job_id: string
          tenant_id: string
          user_id: string
        }
        Insert: {
          created_at?: string
          id?: string
          job_id: string
          tenant_id: string
          user_id: string
        }
        Update: {
          created_at?: string
          id?: string
          job_id?: string
          tenant_id?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "job_bookmarks_job_id_fkey"
            columns: ["job_id"]
            isOneToOne: false
            referencedRelation: "jobs"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "job_bookmarks_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      job_offer_responses: {
        Row: {
          created_at: string
          id: string
          notes: string | null
          offer_letter_id: string
          responded_at: string
          responded_by: string | null
          response: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          id?: string
          notes?: string | null
          offer_letter_id: string
          responded_at?: string
          responded_by?: string | null
          response: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          id?: string
          notes?: string | null
          offer_letter_id?: string
          responded_at?: string
          responded_by?: string | null
          response?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "job_offer_responses_offer_letter_id_fkey"
            columns: ["offer_letter_id"]
            isOneToOne: false
            referencedRelation: "offer_letters"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "job_offer_responses_responded_by_fkey"
            columns: ["responded_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      job_portal_audit_log: {
        Row: {
          action: string
          id: string
          new_data: Json | null
          old_data: Json | null
          performed_at: string
          performed_by: string | null
          record_id: string
          table_name: string
          tenant_id: string
        }
        Insert: {
          action: string
          id?: string
          new_data?: Json | null
          old_data?: Json | null
          performed_at?: string
          performed_by?: string | null
          record_id: string
          table_name: string
          tenant_id: string
        }
        Update: {
          action?: string
          id?: string
          new_data?: Json | null
          old_data?: Json | null
          performed_at?: string
          performed_by?: string | null
          record_id?: string
          table_name?: string
          tenant_id?: string
        }
        Relationships: []
      }
      job_portal_config: {
        Row: {
          created_at: string
          description: string | null
          id: string
          key: string
          tenant_id: string
          updated_at: string
          value: string
        }
        Insert: {
          created_at?: string
          description?: string | null
          id?: string
          key: string
          tenant_id: string
          updated_at?: string
          value: string
        }
        Update: {
          created_at?: string
          description?: string | null
          id?: string
          key?: string
          tenant_id?: string
          updated_at?: string
          value?: string
        }
        Relationships: []
      }
      jobs: {
        Row: {
          application_deadline: string | null
          application_instructions: string | null
          application_management_enabled: boolean | null
          application_url: string | null
          apply_url: string | null
          approval_status: string
          archived_at: string | null
          archived_by: string | null
          closes_at: string | null
          co_owner_id: string | null
          company_id: string | null
          contact_email: string | null
          contact_name: string | null
          contact_phone: string | null
          created_at: string
          created_by: string
          currency: string
          description: string | null
          education_level: string | null
          education_required: string | null
          employer_owner_id: string | null
          experience_required: string | null
          external_apply_url: string | null
          external_url: string | null
          id: string
          is_active: boolean
          is_approved: boolean
          is_rejected: boolean
          is_verified: boolean
          job_origin: string
          job_type: string | null
          location: string | null
          metadata: Json
          opens_at: string | null
          placement_drive_id: string | null
          placement_status: string
          placement_visibility: string
          posted_by: string | null
          published_at: string | null
          rejection_reason: string | null
          requirements: string | null
          reviewed_at: string | null
          reviewed_by: string | null
          salary_max: number | null
          salary_min: number | null
          skills: string[] | null
          status: string
          tenant_id: string
          title: string
          updated_at: string
          updated_by: string | null
          user_id: string | null
        }
        Insert: {
          application_deadline?: string | null
          application_instructions?: string | null
          application_management_enabled?: boolean | null
          application_url?: string | null
          apply_url?: string | null
          approval_status?: string
          archived_at?: string | null
          archived_by?: string | null
          closes_at?: string | null
          co_owner_id?: string | null
          company_id?: string | null
          contact_email?: string | null
          contact_name?: string | null
          contact_phone?: string | null
          created_at?: string
          created_by: string
          currency?: string
          description?: string | null
          education_level?: string | null
          education_required?: string | null
          employer_owner_id?: string | null
          experience_required?: string | null
          external_apply_url?: string | null
          external_url?: string | null
          id?: string
          is_active?: boolean
          is_approved?: boolean
          is_rejected?: boolean
          is_verified?: boolean
          job_origin?: string
          job_type?: string | null
          location?: string | null
          metadata?: Json
          opens_at?: string | null
          placement_drive_id?: string | null
          placement_status?: string
          placement_visibility?: string
          posted_by?: string | null
          published_at?: string | null
          rejection_reason?: string | null
          requirements?: string | null
          reviewed_at?: string | null
          reviewed_by?: string | null
          salary_max?: number | null
          salary_min?: number | null
          skills?: string[] | null
          status?: string
          tenant_id: string
          title: string
          updated_at?: string
          updated_by?: string | null
          user_id?: string | null
        }
        Update: {
          application_deadline?: string | null
          application_instructions?: string | null
          application_management_enabled?: boolean | null
          application_url?: string | null
          apply_url?: string | null
          approval_status?: string
          archived_at?: string | null
          archived_by?: string | null
          closes_at?: string | null
          co_owner_id?: string | null
          company_id?: string | null
          contact_email?: string | null
          contact_name?: string | null
          contact_phone?: string | null
          created_at?: string
          created_by?: string
          currency?: string
          description?: string | null
          education_level?: string | null
          education_required?: string | null
          employer_owner_id?: string | null
          experience_required?: string | null
          external_apply_url?: string | null
          external_url?: string | null
          id?: string
          is_active?: boolean
          is_approved?: boolean
          is_rejected?: boolean
          is_verified?: boolean
          job_origin?: string
          job_type?: string | null
          location?: string | null
          metadata?: Json
          opens_at?: string | null
          placement_drive_id?: string | null
          placement_status?: string
          placement_visibility?: string
          posted_by?: string | null
          published_at?: string | null
          rejection_reason?: string | null
          requirements?: string | null
          reviewed_at?: string | null
          reviewed_by?: string | null
          salary_max?: number | null
          salary_min?: number | null
          skills?: string[] | null
          status?: string
          tenant_id?: string
          title?: string
          updated_at?: string
          updated_by?: string | null
          user_id?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "fk_jobs_company"
            columns: ["company_id"]
            isOneToOne: false
            referencedRelation: "companies"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "fk_jobs_created_by"
            columns: ["created_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "fk_jobs_placement_drive"
            columns: ["placement_drive_id"]
            isOneToOne: false
            referencedRelation: "placement_drives"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "jobs_archived_by_fkey"
            columns: ["archived_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "jobs_co_owner_id_fkey"
            columns: ["co_owner_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "jobs_created_by_fkey"
            columns: ["created_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "jobs_employer_owner_id_fkey"
            columns: ["employer_owner_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "jobs_reviewed_by_fkey"
            columns: ["reviewed_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "jobs_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "jobs_updated_by_fkey"
            columns: ["updated_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      mentee_profiles: {
        Row: {
          bio: string | null
          created_at: string
          goals: Json
          id: string
          is_active: boolean
          tenant_id: string
          updated_at: string
          user_id: string
        }
        Insert: {
          bio?: string | null
          created_at?: string
          goals?: Json
          id?: string
          is_active?: boolean
          tenant_id: string
          updated_at?: string
          user_id: string
        }
        Update: {
          bio?: string | null
          created_at?: string
          goals?: Json
          id?: string
          is_active?: boolean
          tenant_id?: string
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "mentee_profiles_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "mentee_profiles_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      mentees: {
        Row: {
          career_goals: string | null
          created_at: string
          id: string
          preferred_industry: string[] | null
          status: string | null
          tenant_id: string
          updated_at: string
          user_id: string | null
        }
        Insert: {
          career_goals?: string | null
          created_at?: string
          id?: string
          preferred_industry?: string[] | null
          status?: string | null
          tenant_id?: string
          updated_at?: string
          user_id?: string | null
        }
        Update: {
          career_goals?: string | null
          created_at?: string
          id?: string
          preferred_industry?: string[] | null
          status?: string | null
          tenant_id?: string
          updated_at?: string
          user_id?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "mentees_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "mentees_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      mentor_availability: {
        Row: {
          created_at: string
          day_of_week: number
          end_time: string
          id: string
          is_active: boolean
          mentor_profile_id: string
          start_time: string
          tenant_id: string
          timezone: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          day_of_week: number
          end_time: string
          id?: string
          is_active?: boolean
          mentor_profile_id: string
          start_time: string
          tenant_id: string
          timezone?: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          day_of_week?: number
          end_time?: string
          id?: string
          is_active?: boolean
          mentor_profile_id?: string
          start_time?: string
          tenant_id?: string
          timezone?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "mentor_availability_mentor_profile_id_fkey"
            columns: ["mentor_profile_id"]
            isOneToOne: false
            referencedRelation: "mentor_profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      mentor_calendar_auth: {
        Row: {
          access_token_encrypted: string | null
          created_at: string
          id: string
          is_active: boolean
          mentor_profile_id: string
          provider: string
          provider_account_id: string
          refresh_token_encrypted: string | null
          scopes: string | null
          tenant_id: string
          token_expires_at: string | null
          updated_at: string
        }
        Insert: {
          access_token_encrypted?: string | null
          created_at?: string
          id?: string
          is_active?: boolean
          mentor_profile_id: string
          provider: string
          provider_account_id: string
          refresh_token_encrypted?: string | null
          scopes?: string | null
          tenant_id: string
          token_expires_at?: string | null
          updated_at?: string
        }
        Update: {
          access_token_encrypted?: string | null
          created_at?: string
          id?: string
          is_active?: boolean
          mentor_profile_id?: string
          provider?: string
          provider_account_id?: string
          refresh_token_encrypted?: string | null
          scopes?: string | null
          tenant_id?: string
          token_expires_at?: string | null
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "mentor_calendar_auth_mentor_profile_id_fkey"
            columns: ["mentor_profile_id"]
            isOneToOne: false
            referencedRelation: "mentor_profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      mentor_profiles: {
        Row: {
          bio: string | null
          created_at: string
          expertise: Json
          id: string
          is_active: boolean
          max_mentees: number | null
          rating: number | null
          tenant_id: string
          total_sessions: number
          updated_at: string
          user_id: string
        }
        Insert: {
          bio?: string | null
          created_at?: string
          expertise?: Json
          id?: string
          is_active?: boolean
          max_mentees?: number | null
          rating?: number | null
          tenant_id: string
          total_sessions?: number
          updated_at?: string
          user_id: string
        }
        Update: {
          bio?: string | null
          created_at?: string
          expertise?: Json
          id?: string
          is_active?: boolean
          max_mentees?: number | null
          rating?: number | null
          tenant_id?: string
          total_sessions?: number
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "mentor_profiles_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "mentor_profiles_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      mentors: {
        Row: {
          created_at: string
          expertise: string[] | null
          id: string
          max_mentees: number | null
          mentoring_capacity_hours_per_month: number | null
          mentoring_experience_description: string | null
          mentoring_experience_years: number | null
          mentoring_preferences: Json | null
          mentoring_statement: string | null
          status: string | null
          tenant_id: string
          updated_at: string
          user_id: string | null
          visibility_consent: boolean
        }
        Insert: {
          created_at?: string
          expertise?: string[] | null
          id?: string
          max_mentees?: number | null
          mentoring_capacity_hours_per_month?: number | null
          mentoring_experience_description?: string | null
          mentoring_experience_years?: number | null
          mentoring_preferences?: Json | null
          mentoring_statement?: string | null
          status?: string | null
          tenant_id?: string
          updated_at?: string
          user_id?: string | null
          visibility_consent?: boolean
        }
        Update: {
          created_at?: string
          expertise?: string[] | null
          id?: string
          max_mentees?: number | null
          mentoring_capacity_hours_per_month?: number | null
          mentoring_experience_description?: string | null
          mentoring_experience_years?: number | null
          mentoring_preferences?: Json | null
          mentoring_statement?: string | null
          status?: string | null
          tenant_id?: string
          updated_at?: string
          user_id?: string | null
          visibility_consent?: boolean
        }
        Relationships: [
          {
            foreignKeyName: "mentors_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "mentors_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      mentorship_appointments: {
        Row: {
          created_at: string
          duration_minutes: number | null
          id: string
          location: string | null
          notes: string | null
          relationship_id: string
          scheduled_at: string
          status: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          duration_minutes?: number | null
          id?: string
          location?: string | null
          notes?: string | null
          relationship_id: string
          scheduled_at: string
          status?: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          duration_minutes?: number | null
          id?: string
          location?: string | null
          notes?: string | null
          relationship_id?: string
          scheduled_at?: string
          status?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "mentorship_appointments_relationship_id_fkey"
            columns: ["relationship_id"]
            isOneToOne: false
            referencedRelation: "mentorship_relationships"
            referencedColumns: ["id"]
          },
        ]
      }
      mentorship_audit_log: {
        Row: {
          action: string
          actor_id: string | null
          actor_role: string | null
          created_at: string | null
          entity_id: string
          entity_type: string
          id: string
          metadata: Json | null
          new_status: string | null
          old_status: string | null
          reason: string | null
          tenant_id: string
        }
        Insert: {
          action: string
          actor_id?: string | null
          actor_role?: string | null
          created_at?: string | null
          entity_id: string
          entity_type: string
          id?: string
          metadata?: Json | null
          new_status?: string | null
          old_status?: string | null
          reason?: string | null
          tenant_id: string
        }
        Update: {
          action?: string
          actor_id?: string | null
          actor_role?: string | null
          created_at?: string | null
          entity_id?: string
          entity_type?: string
          id?: string
          metadata?: Json | null
          new_status?: string | null
          old_status?: string | null
          reason?: string | null
          tenant_id?: string
        }
        Relationships: []
      }
      mentorship_feedback: {
        Row: {
          comment: string | null
          created_at: string
          from_user_id: string
          id: string
          rating: number | null
          relationship_id: string
          tenant_id: string
          to_user_id: string
        }
        Insert: {
          comment?: string | null
          created_at?: string
          from_user_id: string
          id?: string
          rating?: number | null
          relationship_id: string
          tenant_id: string
          to_user_id: string
        }
        Update: {
          comment?: string | null
          created_at?: string
          from_user_id?: string
          id?: string
          rating?: number | null
          relationship_id?: string
          tenant_id?: string
          to_user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "mentorship_feedback_from_user_id_fkey"
            columns: ["from_user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "mentorship_feedback_relationship_id_fkey"
            columns: ["relationship_id"]
            isOneToOne: false
            referencedRelation: "mentorship_relationships"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "mentorship_feedback_to_user_id_fkey"
            columns: ["to_user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      mentorship_goals: {
        Row: {
          created_at: string
          created_by: string | null
          description: string | null
          id: string
          relationship_id: string
          status: string
          target_date: string | null
          tenant_id: string
          title: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          created_by?: string | null
          description?: string | null
          id?: string
          relationship_id: string
          status?: string
          target_date?: string | null
          tenant_id: string
          title: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          created_by?: string | null
          description?: string | null
          id?: string
          relationship_id?: string
          status?: string
          target_date?: string | null
          tenant_id?: string
          title?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "mentorship_goals_created_by_fkey"
            columns: ["created_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "mentorship_goals_relationship_id_fkey"
            columns: ["relationship_id"]
            isOneToOne: false
            referencedRelation: "mentorship_relationships"
            referencedColumns: ["id"]
          },
        ]
      }
      mentorship_messages: {
        Row: {
          content: string
          created_at: string
          id: string
          relationship_id: string
          sender_id: string
          sent_at: string
          tenant_id: string
        }
        Insert: {
          content: string
          created_at?: string
          id?: string
          relationship_id: string
          sender_id: string
          sent_at?: string
          tenant_id: string
        }
        Update: {
          content?: string
          created_at?: string
          id?: string
          relationship_id?: string
          sender_id?: string
          sent_at?: string
          tenant_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "mentorship_messages_relationship_id_fkey"
            columns: ["relationship_id"]
            isOneToOne: false
            referencedRelation: "mentorship_relationships"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "mentorship_messages_sender_id_fkey"
            columns: ["sender_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      mentorship_plans: {
        Row: {
          created_at: string
          created_by: string | null
          description: string | null
          ends_at: string | null
          id: string
          relationship_id: string
          starts_at: string | null
          status: string
          tenant_id: string
          title: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          created_by?: string | null
          description?: string | null
          ends_at?: string | null
          id?: string
          relationship_id: string
          starts_at?: string | null
          status?: string
          tenant_id: string
          title: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          created_by?: string | null
          description?: string | null
          ends_at?: string | null
          id?: string
          relationship_id?: string
          starts_at?: string | null
          status?: string
          tenant_id?: string
          title?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "mentorship_plans_created_by_fkey"
            columns: ["created_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "mentorship_plans_relationship_id_fkey"
            columns: ["relationship_id"]
            isOneToOne: false
            referencedRelation: "mentorship_relationships"
            referencedColumns: ["id"]
          },
        ]
      }
      mentorship_programs: {
        Row: {
          created_at: string
          created_by: string | null
          description: string | null
          id: string
          is_active: boolean
          max_mentees_per_mentor: number | null
          name: string
          program_id: string | null
          settings: Json
          status: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          created_by?: string | null
          description?: string | null
          id?: string
          is_active?: boolean
          max_mentees_per_mentor?: number | null
          name: string
          program_id?: string | null
          settings?: Json
          status?: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          created_by?: string | null
          description?: string | null
          id?: string
          is_active?: boolean
          max_mentees_per_mentor?: number | null
          name?: string
          program_id?: string | null
          settings?: Json
          status?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "mentorship_programs_created_by_fkey"
            columns: ["created_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "mentorship_programs_program_id_fkey"
            columns: ["program_id"]
            isOneToOne: false
            referencedRelation: "programs"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "mentorship_programs_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      mentorship_progress: {
        Row: {
          achieved_at: string | null
          created_at: string
          goal_id: string
          id: string
          milestone: string
          notes: string | null
          status: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          achieved_at?: string | null
          created_at?: string
          goal_id: string
          id?: string
          milestone: string
          notes?: string | null
          status?: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          achieved_at?: string | null
          created_at?: string
          goal_id?: string
          id?: string
          milestone?: string
          notes?: string | null
          status?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "mentorship_progress_goal_id_fkey"
            columns: ["goal_id"]
            isOneToOne: false
            referencedRelation: "mentorship_goals"
            referencedColumns: ["id"]
          },
        ]
      }
      mentorship_rate_limits: {
        Row: {
          created_at: string
          id: string
          request_count: number
          tenant_id: string
          updated_at: string
          user_id: string
          window_start: string
        }
        Insert: {
          created_at?: string
          id?: string
          request_count?: number
          tenant_id: string
          updated_at?: string
          user_id: string
          window_start?: string
        }
        Update: {
          created_at?: string
          id?: string
          request_count?: number
          tenant_id?: string
          updated_at?: string
          user_id?: string
          window_start?: string
        }
        Relationships: []
      }
      mentorship_relationships: {
        Row: {
          created_at: string
          id: string
          mentorship_id: string
          notes: string | null
          relationship_type: string | null
          status: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          id?: string
          mentorship_id: string
          notes?: string | null
          relationship_type?: string | null
          status?: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          id?: string
          mentorship_id?: string
          notes?: string | null
          relationship_type?: string | null
          status?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "mentorship_relationships_mentorship_id_fkey"
            columns: ["mentorship_id"]
            isOneToOne: false
            referencedRelation: "mentorships"
            referencedColumns: ["id"]
          },
        ]
      }
      mentorship_requests: {
        Row: {
          created_at: string
          google_calendar_event_id: string | null
          google_meet_link: string | null
          id: string
          mentee_id: string | null
          mentor_id: string | null
          mentorship_program_id: string
          message: string | null
          requested_user_id: string
          requester_id: string
          requester_role: string
          responded_at: string | null
          responded_by: string | null
          status: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          google_calendar_event_id?: string | null
          google_meet_link?: string | null
          id?: string
          mentee_id?: string | null
          mentor_id?: string | null
          mentorship_program_id: string
          message?: string | null
          requested_user_id: string
          requester_id: string
          requester_role: string
          responded_at?: string | null
          responded_by?: string | null
          status?: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          google_calendar_event_id?: string | null
          google_meet_link?: string | null
          id?: string
          mentee_id?: string | null
          mentor_id?: string | null
          mentorship_program_id?: string
          message?: string | null
          requested_user_id?: string
          requester_id?: string
          requester_role?: string
          responded_at?: string | null
          responded_by?: string | null
          status?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "mentorship_requests_mentee_id_fkey"
            columns: ["mentee_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "mentorship_requests_mentor_id_fkey"
            columns: ["mentor_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "mentorship_requests_mentorship_program_id_fkey"
            columns: ["mentorship_program_id"]
            isOneToOne: false
            referencedRelation: "mentorship_programs"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "mentorship_requests_requested_user_id_fkey"
            columns: ["requested_user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "mentorship_requests_requester_id_fkey"
            columns: ["requester_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "mentorship_requests_responded_by_fkey"
            columns: ["responded_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "mentorship_requests_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      mentorship_schedule_audit: {
        Row: {
          action: string
          created_at: string | null
          id: string
          mentorship_request_id: string
          new_meeting_link: string | null
          new_scheduled_end_time: string | null
          new_scheduled_start_time: string | null
          old_meeting_link: string | null
          old_scheduled_end_time: string | null
          old_scheduled_start_time: string | null
          performed_by: string
          tenant_id: string
        }
        Insert: {
          action: string
          created_at?: string | null
          id?: string
          mentorship_request_id: string
          new_meeting_link?: string | null
          new_scheduled_end_time?: string | null
          new_scheduled_start_time?: string | null
          old_meeting_link?: string | null
          old_scheduled_end_time?: string | null
          old_scheduled_start_time?: string | null
          performed_by: string
          tenant_id: string
        }
        Update: {
          action?: string
          created_at?: string | null
          id?: string
          mentorship_request_id?: string
          new_meeting_link?: string | null
          new_scheduled_end_time?: string | null
          new_scheduled_start_time?: string | null
          old_meeting_link?: string | null
          old_scheduled_end_time?: string | null
          old_scheduled_start_time?: string | null
          performed_by?: string
          tenant_id?: string
        }
        Relationships: []
      }
      mentorship_session_feedback: {
        Row: {
          comment: string | null
          created_at: string
          from_user_id: string
          id: string
          rating: number | null
          session_id: string
          tenant_id: string
        }
        Insert: {
          comment?: string | null
          created_at?: string
          from_user_id: string
          id?: string
          rating?: number | null
          session_id: string
          tenant_id: string
        }
        Update: {
          comment?: string | null
          created_at?: string
          from_user_id?: string
          id?: string
          rating?: number | null
          session_id?: string
          tenant_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "mentorship_session_feedback_from_user_id_fkey"
            columns: ["from_user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "mentorship_session_feedback_session_id_fkey"
            columns: ["session_id"]
            isOneToOne: false
            referencedRelation: "mentorship_sessions"
            referencedColumns: ["id"]
          },
        ]
      }
      mentorship_sessions: {
        Row: {
          created_at: string
          created_by: string | null
          duration_minutes: number | null
          id: string
          location: string | null
          notes: string | null
          relationship_id: string
          scheduled_at: string
          status: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          created_by?: string | null
          duration_minutes?: number | null
          id?: string
          location?: string | null
          notes?: string | null
          relationship_id: string
          scheduled_at: string
          status?: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          created_by?: string | null
          duration_minutes?: number | null
          id?: string
          location?: string | null
          notes?: string | null
          relationship_id?: string
          scheduled_at?: string
          status?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "mentorship_sessions_created_by_fkey"
            columns: ["created_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "mentorship_sessions_relationship_id_fkey"
            columns: ["relationship_id"]
            isOneToOne: false
            referencedRelation: "mentorship_relationships"
            referencedColumns: ["id"]
          },
        ]
      }
      mentorships: {
        Row: {
          created_at: string
          end_date: string | null
          id: string
          mentee_id: string
          mentor_id: string
          mentorship_program_id: string
          start_date: string | null
          status: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          end_date?: string | null
          id?: string
          mentee_id: string
          mentor_id: string
          mentorship_program_id: string
          start_date?: string | null
          status?: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          end_date?: string | null
          id?: string
          mentee_id?: string
          mentor_id?: string
          mentorship_program_id?: string
          start_date?: string | null
          status?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "mentorships_mentee_id_fkey"
            columns: ["mentee_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "mentorships_mentor_id_fkey"
            columns: ["mentor_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "mentorships_mentorship_program_id_fkey"
            columns: ["mentorship_program_id"]
            isOneToOne: false
            referencedRelation: "mentorship_programs"
            referencedColumns: ["id"]
          },
        ]
      }
      messages: {
        Row: {
          content: string
          conversation_id: string
          created_at: string
          id: string
          sender_id: string
          sent_at: string
          tenant_id: string
        }
        Insert: {
          content: string
          conversation_id: string
          created_at?: string
          id?: string
          sender_id: string
          sent_at?: string
          tenant_id: string
        }
        Update: {
          content?: string
          conversation_id?: string
          created_at?: string
          id?: string
          sender_id?: string
          sent_at?: string
          tenant_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "messages_conversation_id_fkey"
            columns: ["conversation_id"]
            isOneToOne: false
            referencedRelation: "conversations"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "messages_sender_id_fkey"
            columns: ["sender_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      module_catalog: {
        Row: {
          created_at: string
          description: string | null
          display_name: string
          id: string
          is_active: boolean
          module_key: string
        }
        Insert: {
          created_at?: string
          description?: string | null
          display_name: string
          id?: string
          is_active?: boolean
          module_key: string
        }
        Update: {
          created_at?: string
          description?: string | null
          display_name?: string
          id?: string
          is_active?: boolean
          module_key?: string
        }
        Relationships: []
      }
      module_templates: {
        Row: {
          config_schema: Json
          created_at: string
          default_config: Json
          description: string | null
          id: string
          is_active: boolean
          module_key: string
          name: string
          template_key: string
          updated_at: string
        }
        Insert: {
          config_schema?: Json
          created_at?: string
          default_config?: Json
          description?: string | null
          id?: string
          is_active?: boolean
          module_key: string
          name: string
          template_key: string
          updated_at?: string
        }
        Update: {
          config_schema?: Json
          created_at?: string
          default_config?: Json
          description?: string | null
          id?: string
          is_active?: boolean
          module_key?: string
          name?: string
          template_key?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "module_templates_module_key_fkey"
            columns: ["module_key"]
            isOneToOne: false
            referencedRelation: "module_catalog"
            referencedColumns: ["module_key"]
          },
        ]
      }
      networking_group_members: {
        Row: {
          created_at: string
          id: string
          joined_at: string
          networking_group_id: string
          role: string
          tenant_id: string
          updated_at: string
          user_id: string
        }
        Insert: {
          created_at?: string
          id?: string
          joined_at?: string
          networking_group_id: string
          role?: string
          tenant_id: string
          updated_at?: string
          user_id: string
        }
        Update: {
          created_at?: string
          id?: string
          joined_at?: string
          networking_group_id?: string
          role?: string
          tenant_id?: string
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "networking_group_members_networking_group_id_fkey"
            columns: ["networking_group_id"]
            isOneToOne: false
            referencedRelation: "networking_groups"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "networking_group_members_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      networking_groups: {
        Row: {
          created_at: string
          created_by: string
          description: string | null
          id: string
          name: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          created_by: string
          description?: string | null
          id?: string
          name: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          created_by?: string
          description?: string | null
          id?: string
          name?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "networking_groups_created_by_fkey"
            columns: ["created_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "networking_groups_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      news: {
        Row: {
          author_id: string | null
          category_id: string | null
          content: string
          created_at: string
          excerpt: string | null
          expires_at: string | null
          featured: boolean | null
          featured_image_path: string | null
          featured_image_url: string | null
          group_id: string | null
          id: string
          published_at: string | null
          scheduled_at: string | null
          seo_description: string | null
          seo_title: string | null
          slug: string
          status: string
          tenant_id: string
          title: string
          updated_at: string
          view_count: number | null
        }
        Insert: {
          author_id?: string | null
          category_id?: string | null
          content: string
          created_at?: string
          excerpt?: string | null
          expires_at?: string | null
          featured?: boolean | null
          featured_image_path?: string | null
          featured_image_url?: string | null
          group_id?: string | null
          id?: string
          published_at?: string | null
          scheduled_at?: string | null
          seo_description?: string | null
          seo_title?: string | null
          slug: string
          status?: string
          tenant_id?: string
          title: string
          updated_at?: string
          view_count?: number | null
        }
        Update: {
          author_id?: string | null
          category_id?: string | null
          content?: string
          created_at?: string
          excerpt?: string | null
          expires_at?: string | null
          featured?: boolean | null
          featured_image_path?: string | null
          featured_image_url?: string | null
          group_id?: string | null
          id?: string
          published_at?: string | null
          scheduled_at?: string | null
          seo_description?: string | null
          seo_title?: string | null
          slug?: string
          status?: string
          tenant_id?: string
          title?: string
          updated_at?: string
          view_count?: number | null
        }
        Relationships: [
          {
            foreignKeyName: "news_author_id_fkey"
            columns: ["author_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "news_category_id_fkey"
            columns: ["category_id"]
            isOneToOne: false
            referencedRelation: "news_categories"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "news_group_id_fkey"
            columns: ["group_id"]
            isOneToOne: false
            referencedRelation: "groups"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "news_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      news_audit_log: {
        Row: {
          action: string
          actor_id: string | null
          created_at: string | null
          entity_id: string
          id: string
          metadata: Json | null
          new_featured: boolean | null
          new_status: string | null
          old_featured: boolean | null
          old_status: string | null
          tenant_id: string
        }
        Insert: {
          action: string
          actor_id?: string | null
          created_at?: string | null
          entity_id: string
          id?: string
          metadata?: Json | null
          new_featured?: boolean | null
          new_status?: string | null
          old_featured?: boolean | null
          old_status?: string | null
          tenant_id: string
        }
        Update: {
          action?: string
          actor_id?: string | null
          created_at?: string | null
          entity_id?: string
          id?: string
          metadata?: Json | null
          new_featured?: boolean | null
          new_status?: string | null
          old_featured?: boolean | null
          old_status?: string | null
          tenant_id?: string
        }
        Relationships: []
      }
      news_categories: {
        Row: {
          created_at: string
          description: string | null
          id: string
          name: string
          slug: string
          tenant_id: string
        }
        Insert: {
          created_at?: string
          description?: string | null
          id?: string
          name: string
          slug: string
          tenant_id?: string
        }
        Update: {
          created_at?: string
          description?: string | null
          id?: string
          name?: string
          slug?: string
          tenant_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "news_categories_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      news_comment_audit_log: {
        Row: {
          action: string
          actor_id: string | null
          comment_id: string
          created_at: string | null
          id: string
          new_content: string | null
          news_id: string
          old_content: string | null
          tenant_id: string
        }
        Insert: {
          action: string
          actor_id?: string | null
          comment_id: string
          created_at?: string | null
          id?: string
          new_content?: string | null
          news_id: string
          old_content?: string | null
          tenant_id: string
        }
        Update: {
          action?: string
          actor_id?: string | null
          comment_id?: string
          created_at?: string | null
          id?: string
          new_content?: string | null
          news_id?: string
          old_content?: string | null
          tenant_id?: string
        }
        Relationships: []
      }
      news_comments: {
        Row: {
          content: string
          created_at: string
          id: string
          news_id: string
          parent_id: string | null
          tenant_id: string
          updated_at: string
          user_id: string
        }
        Insert: {
          content: string
          created_at?: string
          id?: string
          news_id: string
          parent_id?: string | null
          tenant_id: string
          updated_at?: string
          user_id: string
        }
        Update: {
          content?: string
          created_at?: string
          id?: string
          news_id?: string
          parent_id?: string | null
          tenant_id?: string
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "news_comments_news_id_fkey"
            columns: ["news_id"]
            isOneToOne: false
            referencedRelation: "news"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "news_comments_parent_id_fkey"
            columns: ["parent_id"]
            isOneToOne: false
            referencedRelation: "news_comments"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "news_comments_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      news_views: {
        Row: {
          id: string
          ip_address: string | null
          news_id: string
          tenant_id: string
          user_id: string | null
          viewed_at: string
        }
        Insert: {
          id?: string
          ip_address?: string | null
          news_id: string
          tenant_id: string
          user_id?: string | null
          viewed_at?: string
        }
        Update: {
          id?: string
          ip_address?: string | null
          news_id?: string
          tenant_id?: string
          user_id?: string | null
          viewed_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "news_views_news_id_fkey"
            columns: ["news_id"]
            isOneToOne: false
            referencedRelation: "news"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "news_views_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      notification_audit: {
        Row: {
          created_at: string
          created_by: string | null
          event_type: string
          id: string
          metadata: Json
          notification_id: string
          tenant_id: string
        }
        Insert: {
          created_at?: string
          created_by?: string | null
          event_type: string
          id?: string
          metadata?: Json
          notification_id: string
          tenant_id: string
        }
        Update: {
          created_at?: string
          created_by?: string | null
          event_type?: string
          id?: string
          metadata?: Json
          notification_id?: string
          tenant_id?: string
        }
        Relationships: []
      }
      notification_audit_log: {
        Row: {
          created_at: string
          error_message: string | null
          id: string
          metadata: Json | null
          notification_id: string | null
          notification_type: string
          recipient_id: string
          sent_via: string[] | null
          success: boolean
          tenant_id: string
        }
        Insert: {
          created_at?: string
          error_message?: string | null
          id?: string
          metadata?: Json | null
          notification_id?: string | null
          notification_type: string
          recipient_id: string
          sent_via?: string[] | null
          success?: boolean
          tenant_id: string
        }
        Update: {
          created_at?: string
          error_message?: string | null
          id?: string
          metadata?: Json | null
          notification_id?: string | null
          notification_type?: string
          recipient_id?: string
          sent_via?: string[] | null
          success?: boolean
          tenant_id?: string
        }
        Relationships: []
      }
      notification_delivery_log: {
        Row: {
          channel: Database["public"]["Enums"]["notification_channel_enum"]
          created_at: string
          delivered_at: string | null
          error_message: string | null
          failed_at: string | null
          id: string
          notification_id: string
          provider: string | null
          provider_response: Json | null
          sent_at: string | null
          status: Database["public"]["Enums"]["notification_status_enum"]
          tenant_id: string
          updated_at: string
        }
        Insert: {
          channel: Database["public"]["Enums"]["notification_channel_enum"]
          created_at?: string
          delivered_at?: string | null
          error_message?: string | null
          failed_at?: string | null
          id?: string
          notification_id: string
          provider?: string | null
          provider_response?: Json | null
          sent_at?: string | null
          status: Database["public"]["Enums"]["notification_status_enum"]
          tenant_id: string
          updated_at?: string
        }
        Update: {
          channel?: Database["public"]["Enums"]["notification_channel_enum"]
          created_at?: string
          delivered_at?: string | null
          error_message?: string | null
          failed_at?: string | null
          id?: string
          notification_id?: string
          provider?: string | null
          provider_response?: Json | null
          sent_at?: string | null
          status?: Database["public"]["Enums"]["notification_status_enum"]
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "notification_delivery_log_notification_id_fkey"
            columns: ["notification_id"]
            isOneToOne: false
            referencedRelation: "bell_notifications"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "notification_delivery_log_notification_id_fkey"
            columns: ["notification_id"]
            isOneToOne: false
            referencedRelation: "notifications"
            referencedColumns: ["id"]
          },
        ]
      }
      notification_digest_queue: {
        Row: {
          created_at: string
          digest_type: string
          id: string
          processed_at: string | null
          result: Json | null
          scheduled_for: string
          status: string
          tenant_id: string
          updated_at: string
          user_id: string
        }
        Insert: {
          created_at?: string
          digest_type: string
          id?: string
          processed_at?: string | null
          result?: Json | null
          scheduled_for: string
          status?: string
          tenant_id: string
          updated_at?: string
          user_id: string
        }
        Update: {
          created_at?: string
          digest_type?: string
          id?: string
          processed_at?: string | null
          result?: Json | null
          scheduled_for?: string
          status?: string
          tenant_id?: string
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "notification_digest_queue_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "notification_digest_queue_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      notification_digests: {
        Row: {
          created_at: string
          digest_type: string
          frequency: Database["public"]["Enums"]["digest_frequency_enum"]
          id: string
          is_enabled: boolean
          last_digest_at: string | null
          next_digest_at: string | null
          tenant_id: string
          updated_at: string
          user_id: string
        }
        Insert: {
          created_at?: string
          digest_type: string
          frequency: Database["public"]["Enums"]["digest_frequency_enum"]
          id?: string
          is_enabled?: boolean
          last_digest_at?: string | null
          next_digest_at?: string | null
          tenant_id: string
          updated_at?: string
          user_id: string
        }
        Update: {
          created_at?: string
          digest_type?: string
          frequency?: Database["public"]["Enums"]["digest_frequency_enum"]
          id?: string
          is_enabled?: boolean
          last_digest_at?: string | null
          next_digest_at?: string | null
          tenant_id?: string
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "notification_digests_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "notification_digests_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      notification_events: {
        Row: {
          created_at: string
          event_type: string
          id: string
          payload: Json
          processed_at: string | null
          severity: Database["public"]["Enums"]["notification_event_severity_enum"]
          tenant_id: string
          triggered_by: string | null
          updated_at: string
        }
        Insert: {
          created_at?: string
          event_type: string
          id?: string
          payload?: Json
          processed_at?: string | null
          severity?: Database["public"]["Enums"]["notification_event_severity_enum"]
          tenant_id: string
          triggered_by?: string | null
          updated_at?: string
        }
        Update: {
          created_at?: string
          event_type?: string
          id?: string
          payload?: Json
          processed_at?: string | null
          severity?: Database["public"]["Enums"]["notification_event_severity_enum"]
          tenant_id?: string
          triggered_by?: string | null
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "notification_events_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "notification_events_triggered_by_fkey"
            columns: ["triggered_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      notification_preferences: {
        Row: {
          channel: Database["public"]["Enums"]["notification_channel_enum"]
          created_at: string
          id: string
          is_enabled: boolean
          notification_type: string | null
          quiet_hours_end: string | null
          quiet_hours_start: string | null
          tenant_id: string
          updated_at: string
          user_id: string
        }
        Insert: {
          channel: Database["public"]["Enums"]["notification_channel_enum"]
          created_at?: string
          id?: string
          is_enabled?: boolean
          notification_type?: string | null
          quiet_hours_end?: string | null
          quiet_hours_start?: string | null
          tenant_id: string
          updated_at?: string
          user_id: string
        }
        Update: {
          channel?: Database["public"]["Enums"]["notification_channel_enum"]
          created_at?: string
          id?: string
          is_enabled?: boolean
          notification_type?: string | null
          quiet_hours_end?: string | null
          quiet_hours_start?: string | null
          tenant_id?: string
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "notification_preferences_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "notification_preferences_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      notification_provider_configs: {
        Row: {
          channel: Database["public"]["Enums"]["notification_channel_enum"]
          config: Json
          created_at: string
          created_by: string | null
          id: string
          is_active: boolean
          provider: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          channel: Database["public"]["Enums"]["notification_channel_enum"]
          config?: Json
          created_at?: string
          created_by?: string | null
          id?: string
          is_active?: boolean
          provider: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          channel?: Database["public"]["Enums"]["notification_channel_enum"]
          config?: Json
          created_at?: string
          created_by?: string | null
          id?: string
          is_active?: boolean
          provider?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "notification_provider_configs_created_by_fkey"
            columns: ["created_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "notification_provider_configs_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      notifications: {
        Row: {
          body: string | null
          channel: Database["public"]["Enums"]["notification_channel_enum"]
          created_at: string
          id: string
          is_read: boolean
          notification_type: string
          payload: Json
          read_at: string | null
          scheduled_at: string | null
          sent_at: string | null
          status: Database["public"]["Enums"]["notification_status_enum"]
          tenant_id: string
          title: string
          updated_at: string
          user_id: string
        }
        Insert: {
          body?: string | null
          channel?: Database["public"]["Enums"]["notification_channel_enum"]
          created_at?: string
          id?: string
          is_read?: boolean
          notification_type: string
          payload?: Json
          read_at?: string | null
          scheduled_at?: string | null
          sent_at?: string | null
          status?: Database["public"]["Enums"]["notification_status_enum"]
          tenant_id: string
          title: string
          updated_at?: string
          user_id: string
        }
        Update: {
          body?: string | null
          channel?: Database["public"]["Enums"]["notification_channel_enum"]
          created_at?: string
          id?: string
          is_read?: boolean
          notification_type?: string
          payload?: Json
          read_at?: string | null
          scheduled_at?: string | null
          sent_at?: string | null
          status?: Database["public"]["Enums"]["notification_status_enum"]
          tenant_id?: string
          title?: string
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "notifications_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "notifications_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      oauth_tokens: {
        Row: {
          access_token: string | null
          created_at: string
          expires_at: string | null
          id: string
          provider: string
          refresh_token: string | null
          scope: string | null
          updated_at: string
          user_id: string
        }
        Insert: {
          access_token?: string | null
          created_at?: string
          expires_at?: string | null
          id?: string
          provider: string
          refresh_token?: string | null
          scope?: string | null
          updated_at?: string
          user_id: string
        }
        Update: {
          access_token?: string | null
          created_at?: string
          expires_at?: string | null
          id?: string
          provider?: string
          refresh_token?: string | null
          scope?: string | null
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "oauth_tokens_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      offer_letters: {
        Row: {
          created_at: string
          currency: string | null
          expires_at: string | null
          id: string
          job_application_id: string
          joining_date: string | null
          offer_amount: number | null
          sent_at: string | null
          sent_by: string | null
          status: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          currency?: string | null
          expires_at?: string | null
          id?: string
          job_application_id: string
          joining_date?: string | null
          offer_amount?: number | null
          sent_at?: string | null
          sent_by?: string | null
          status?: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          currency?: string | null
          expires_at?: string | null
          id?: string
          job_application_id?: string
          joining_date?: string | null
          offer_amount?: number | null
          sent_at?: string | null
          sent_by?: string | null
          status?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "offer_letters_job_application_id_fkey"
            columns: ["job_application_id"]
            isOneToOne: false
            referencedRelation: "job_applications"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "offer_letters_sent_by_fkey"
            columns: ["sent_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      package_features: {
        Row: {
          created_at: string
          feature_id: string
          id: string
          package_id: string
          tenant_id: string
        }
        Insert: {
          created_at?: string
          feature_id: string
          id?: string
          package_id: string
          tenant_id: string
        }
        Update: {
          created_at?: string
          feature_id?: string
          id?: string
          package_id?: string
          tenant_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "package_features_feature_id_fkey"
            columns: ["feature_id"]
            isOneToOne: false
            referencedRelation: "feature_catalog"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "package_features_package_id_fkey"
            columns: ["package_id"]
            isOneToOne: false
            referencedRelation: "packages"
            referencedColumns: ["id"]
          },
        ]
      }
      packages: {
        Row: {
          created_at: string
          description: string | null
          display_name: string
          id: string
          is_active: boolean
          package_key: string
          tenant_id: string
        }
        Insert: {
          created_at?: string
          description?: string | null
          display_name: string
          id?: string
          is_active?: boolean
          package_key: string
          tenant_id: string
        }
        Update: {
          created_at?: string
          description?: string | null
          display_name?: string
          id?: string
          is_active?: boolean
          package_key?: string
          tenant_id?: string
        }
        Relationships: []
      }
      password_reset_tokens: {
        Row: {
          created_at: string
          expires_at: string
          id: string
          profile_id: string
          tenant_id: string
          token_hash: string
          used_at: string | null
        }
        Insert: {
          created_at?: string
          expires_at: string
          id?: string
          profile_id: string
          tenant_id: string
          token_hash: string
          used_at?: string | null
        }
        Update: {
          created_at?: string
          expires_at?: string
          id?: string
          profile_id?: string
          tenant_id?: string
          token_hash?: string
          used_at?: string | null
        }
        Relationships: []
      }
      payment_rate_limits: {
        Row: {
          action_type: string
          id: string
          request_count: number
          tenant_id: string
          user_id: string
          window_start: string
        }
        Insert: {
          action_type: string
          id?: string
          request_count?: number
          tenant_id: string
          user_id: string
          window_start?: string
        }
        Update: {
          action_type?: string
          id?: string
          request_count?: number
          tenant_id?: string
          user_id?: string
          window_start?: string
        }
        Relationships: []
      }
      payment_settings: {
        Row: {
          description: string | null
          key: string
          tenant_id: string
          updated_at: string | null
          updated_by: string | null
          value: string
          value_type: string
        }
        Insert: {
          description?: string | null
          key: string
          tenant_id: string
          updated_at?: string | null
          updated_by?: string | null
          value: string
          value_type: string
        }
        Update: {
          description?: string | null
          key?: string
          tenant_id?: string
          updated_at?: string | null
          updated_by?: string | null
          value?: string
          value_type?: string
        }
        Relationships: []
      }
      permission_catalog: {
        Row: {
          created_at: string
          description: string | null
          display_name: string
          id: string
          is_platform_level: boolean
          name: string
        }
        Insert: {
          created_at?: string
          description?: string | null
          display_name: string
          id?: string
          is_platform_level?: boolean
          name: string
        }
        Update: {
          created_at?: string
          description?: string | null
          display_name?: string
          id?: string
          is_platform_level?: boolean
          name?: string
        }
        Relationships: []
      }
      placement_drives: {
        Row: {
          created_at: string
          created_by: string | null
          description: string | null
          ends_at: string | null
          id: string
          name: string
          starts_at: string | null
          status: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          created_by?: string | null
          description?: string | null
          ends_at?: string | null
          id?: string
          name: string
          starts_at?: string | null
          status?: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          created_by?: string | null
          description?: string | null
          ends_at?: string | null
          id?: string
          name?: string
          starts_at?: string | null
          status?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "placement_drives_created_by_fkey"
            columns: ["created_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "placement_drives_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      placement_eligibility_overrides: {
        Row: {
          created_at: string
          created_by: string | null
          id: string
          is_eligible: boolean
          placement_eligibility_rule_id: string
          reason: string | null
          student_placement_profile_id: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          created_by?: string | null
          id?: string
          is_eligible: boolean
          placement_eligibility_rule_id: string
          reason?: string | null
          student_placement_profile_id: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          created_by?: string | null
          id?: string
          is_eligible?: boolean
          placement_eligibility_rule_id?: string
          reason?: string | null
          student_placement_profile_id?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "placement_eligibility_overrid_placement_eligibility_rule_i_fkey"
            columns: ["placement_eligibility_rule_id"]
            isOneToOne: false
            referencedRelation: "placement_eligibility_rules"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "placement_eligibility_overrid_student_placement_profile_id_fkey"
            columns: ["student_placement_profile_id"]
            isOneToOne: false
            referencedRelation: "student_placement_profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "placement_eligibility_overrides_created_by_fkey"
            columns: ["created_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      placement_eligibility_rules: {
        Row: {
          created_at: string
          created_by: string | null
          criteria: Json
          description: string | null
          id: string
          is_active: boolean
          name: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          created_by?: string | null
          criteria?: Json
          description?: string | null
          id?: string
          is_active?: boolean
          name: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          created_by?: string | null
          criteria?: Json
          description?: string | null
          id?: string
          is_active?: boolean
          name?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "placement_eligibility_rules_created_by_fkey"
            columns: ["created_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "placement_eligibility_rules_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      platform_memberships: {
        Row: {
          granted_at: string
          granted_by: string | null
          id: string
          is_active: boolean
          platform_role: Database["public"]["Enums"]["platform_role_enum"]
          reason: string | null
          revoked_at: string | null
          revoked_by: string | null
          user_id: string
        }
        Insert: {
          granted_at?: string
          granted_by?: string | null
          id?: string
          is_active?: boolean
          platform_role: Database["public"]["Enums"]["platform_role_enum"]
          reason?: string | null
          revoked_at?: string | null
          revoked_by?: string | null
          user_id: string
        }
        Update: {
          granted_at?: string
          granted_by?: string | null
          id?: string
          is_active?: boolean
          platform_role?: Database["public"]["Enums"]["platform_role_enum"]
          reason?: string | null
          revoked_at?: string | null
          revoked_by?: string | null
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "platform_memberships_granted_by_fkey"
            columns: ["granted_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "platform_memberships_revoked_by_fkey"
            columns: ["revoked_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "platform_memberships_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      privacy_consents: {
        Row: {
          consent_type: string
          consent_version: string
          created_at: string
          granted: boolean
          id: string
          source: string | null
          tenant_id: string
          updated_at: string
          user_id: string
        }
        Insert: {
          consent_type: string
          consent_version: string
          created_at?: string
          granted?: boolean
          id?: string
          source?: string | null
          tenant_id: string
          updated_at?: string
          user_id: string
        }
        Update: {
          consent_type?: string
          consent_version?: string
          created_at?: string
          granted?: boolean
          id?: string
          source?: string | null
          tenant_id?: string
          updated_at?: string
          user_id?: string
        }
        Relationships: []
      }
      privacy_incidents: {
        Row: {
          affected_users_count: number | null
          created_at: string
          details: string | null
          id: string
          incident_type: string
          reported_by: string | null
          resolved_at: string | null
          severity: string
          status: string
          summary: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          affected_users_count?: number | null
          created_at?: string
          details?: string | null
          id?: string
          incident_type: string
          reported_by?: string | null
          resolved_at?: string | null
          severity: string
          status?: string
          summary: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          affected_users_count?: number | null
          created_at?: string
          details?: string | null
          id?: string
          incident_type?: string
          reported_by?: string | null
          resolved_at?: string | null
          severity?: string
          status?: string
          summary?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: []
      }
      profile_achievements: {
        Row: {
          created_at: string
          date_achieved: string | null
          description: string | null
          id: string
          issuer: string | null
          profile_id: string
          tenant_id: string
          title: string
          updated_at: string
          url: string | null
          visibility: string
        }
        Insert: {
          created_at?: string
          date_achieved?: string | null
          description?: string | null
          id?: string
          issuer?: string | null
          profile_id: string
          tenant_id: string
          title: string
          updated_at?: string
          url?: string | null
          visibility?: string
        }
        Update: {
          created_at?: string
          date_achieved?: string | null
          description?: string | null
          id?: string
          issuer?: string | null
          profile_id?: string
          tenant_id?: string
          title?: string
          updated_at?: string
          url?: string | null
          visibility?: string
        }
        Relationships: [
          {
            foreignKeyName: "profile_achievements_profile_id_fkey"
            columns: ["profile_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      profile_approval_audit: {
        Row: {
          admin_id: string
          created_at: string
          decision: string
          id: string
          new_alumni_verification_status: string | null
          new_approval_status:
            | Database["public"]["Enums"]["profile_approval_status"]
            | null
          new_is_approved: boolean | null
          notes: string | null
          old_alumni_verification_status: string | null
          old_approval_status:
            | Database["public"]["Enums"]["profile_approval_status"]
            | null
          old_is_approved: boolean | null
          profile_id: string
          tenant_id: string
        }
        Insert: {
          admin_id: string
          created_at?: string
          decision: string
          id?: string
          new_alumni_verification_status?: string | null
          new_approval_status?:
            | Database["public"]["Enums"]["profile_approval_status"]
            | null
          new_is_approved?: boolean | null
          notes?: string | null
          old_alumni_verification_status?: string | null
          old_approval_status?:
            | Database["public"]["Enums"]["profile_approval_status"]
            | null
          old_is_approved?: boolean | null
          profile_id: string
          tenant_id: string
        }
        Update: {
          admin_id?: string
          created_at?: string
          decision?: string
          id?: string
          new_alumni_verification_status?: string | null
          new_approval_status?:
            | Database["public"]["Enums"]["profile_approval_status"]
            | null
          new_is_approved?: boolean | null
          notes?: string | null
          old_alumni_verification_status?: string | null
          old_approval_status?:
            | Database["public"]["Enums"]["profile_approval_status"]
            | null
          old_is_approved?: boolean | null
          profile_id?: string
          tenant_id?: string
        }
        Relationships: []
      }
      profile_approval_log: {
        Row: {
          changed_at: string
          changed_by: string | null
          id: number
          new_approval_status:
            | Database["public"]["Enums"]["profile_approval_status"]
            | null
          new_is_active: boolean | null
          new_is_deleted: boolean | null
          new_show_in_directory: boolean | null
          notes: string | null
          old_approval_status:
            | Database["public"]["Enums"]["profile_approval_status"]
            | null
          old_is_active: boolean | null
          old_is_deleted: boolean | null
          old_show_in_directory: boolean | null
          profile_id: string
          tenant_id: string
        }
        Insert: {
          changed_at?: string
          changed_by?: string | null
          id?: number
          new_approval_status?:
            | Database["public"]["Enums"]["profile_approval_status"]
            | null
          new_is_active?: boolean | null
          new_is_deleted?: boolean | null
          new_show_in_directory?: boolean | null
          notes?: string | null
          old_approval_status?:
            | Database["public"]["Enums"]["profile_approval_status"]
            | null
          old_is_active?: boolean | null
          old_is_deleted?: boolean | null
          old_show_in_directory?: boolean | null
          profile_id: string
          tenant_id: string
        }
        Update: {
          changed_at?: string
          changed_by?: string | null
          id?: number
          new_approval_status?:
            | Database["public"]["Enums"]["profile_approval_status"]
            | null
          new_is_active?: boolean | null
          new_is_deleted?: boolean | null
          new_show_in_directory?: boolean | null
          notes?: string | null
          old_approval_status?:
            | Database["public"]["Enums"]["profile_approval_status"]
            | null
          old_is_active?: boolean | null
          old_is_deleted?: boolean | null
          old_show_in_directory?: boolean | null
          profile_id?: string
          tenant_id?: string
        }
        Relationships: []
      }
      profile_approval_workflow: {
        Row: {
          change_summary: Json
          created_at: string
          id: string
          profile_id: string
          requested_by: string
          reviewed_at: string | null
          reviewed_by: string | null
          status: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          change_summary?: Json
          created_at?: string
          id?: string
          profile_id: string
          requested_by: string
          reviewed_at?: string | null
          reviewed_by?: string | null
          status?: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          change_summary?: Json
          created_at?: string
          id?: string
          profile_id?: string
          requested_by?: string
          reviewed_at?: string | null
          reviewed_by?: string | null
          status?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "profile_approval_workflow_profile_id_fkey"
            columns: ["profile_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "profile_approval_workflow_requested_by_fkey"
            columns: ["requested_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "profile_approval_workflow_reviewed_by_fkey"
            columns: ["reviewed_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "profile_approval_workflow_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      profile_bookmarks: {
        Row: {
          bookmarked_profile_id: string
          created_at: string
          id: string
          profile_id: string
          updated_at: string
        }
        Insert: {
          bookmarked_profile_id: string
          created_at?: string
          id?: string
          profile_id: string
          updated_at?: string
        }
        Update: {
          bookmarked_profile_id?: string
          created_at?: string
          id?: string
          profile_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "profile_bookmarks_bookmarked_profile_id_fkey"
            columns: ["bookmarked_profile_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "profile_bookmarks_profile_id_fkey"
            columns: ["profile_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      profile_degrees: {
        Row: {
          created_at: string
          degree_name: string
          end_year: number | null
          field_of_study: string | null
          id: string
          institution_name: string | null
          is_verified: boolean
          profile_id: string
          start_year: number | null
          tenant_id: string
          updated_at: string
          visibility: string
        }
        Insert: {
          created_at?: string
          degree_name: string
          end_year?: number | null
          field_of_study?: string | null
          id?: string
          institution_name?: string | null
          is_verified?: boolean
          profile_id: string
          start_year?: number | null
          tenant_id: string
          updated_at?: string
          visibility?: string
        }
        Update: {
          created_at?: string
          degree_name?: string
          end_year?: number | null
          field_of_study?: string | null
          id?: string
          institution_name?: string | null
          is_verified?: boolean
          profile_id?: string
          start_year?: number | null
          tenant_id?: string
          updated_at?: string
          visibility?: string
        }
        Relationships: [
          {
            foreignKeyName: "profile_degrees_profile_id_fkey"
            columns: ["profile_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      profile_field_templates: {
        Row: {
          created_at: string
          field_key: string
          field_type: string
          id: string
          is_active: boolean
          is_required: boolean
          label: string
          options: Json
          sort_order: number
          tenant_id: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          field_key: string
          field_type?: string
          id?: string
          is_active?: boolean
          is_required?: boolean
          label: string
          options?: Json
          sort_order?: number
          tenant_id: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          field_key?: string
          field_type?: string
          id?: string
          is_active?: boolean
          is_required?: boolean
          label?: string
          options?: Json
          sort_order?: number
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "profile_field_templates_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      profile_views: {
        Row: {
          created_at: string
          id: string
          tenant_id: string
          updated_at: string
          viewed_profile_id: string
          viewer_profile_id: string
        }
        Insert: {
          created_at?: string
          id?: string
          tenant_id: string
          updated_at?: string
          viewed_profile_id: string
          viewer_profile_id: string
        }
        Update: {
          created_at?: string
          id?: string
          tenant_id?: string
          updated_at?: string
          viewed_profile_id?: string
          viewer_profile_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "profile_views_viewed_profile_id_fkey"
            columns: ["viewed_profile_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "profile_views_viewer_profile_id_fkey"
            columns: ["viewer_profile_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      profiles: {
        Row: {
          about: string | null
          avatar_url: string | null
          bio: string | null
          company_name: string | null
          company_size: string | null
          company_website: string | null
          created_at: string
          current_job_title: string | null
          current_position: string | null
          default_tenant_id: string | null
          degree_code: string | null
          degree_program: string | null
          department_id: string | null
          email: string
          expected_graduation_year: number | null
          first_name: string | null
          full_name: string | null
          graduation_year: number | null
          headline: string | null
          id: string
          industry: string | null
          is_active: boolean | null
          is_available_for_mentorship: boolean
          is_deleted: boolean
          is_private: boolean
          is_profile_complete: boolean | null
          last_name: string | null
          lifecycle_status: string
          linkedin_url: string | null
          location: string | null
          mentorship_topics: string[] | null
          onboarding_completed: boolean
          onboarding_completed_at: string | null
          onboarding_skipped: boolean
          phone: string | null
          phone_number: string | null
          profile_visibility: string
          resume_url: string | null
          searchable_in_directory: boolean
          show_contact_info: boolean
          show_email: boolean
          show_in_directory: boolean
          show_phone: boolean
          tenant_id: string
          twitter_url: string | null
          updated_at: string
          wants_job_alerts: boolean
          website_url: string | null
          whatsapp_connected_at: string | null
          whatsapp_phone: string | null
        }
        Insert: {
          about?: string | null
          avatar_url?: string | null
          bio?: string | null
          company_name?: string | null
          company_size?: string | null
          company_website?: string | null
          created_at?: string
          current_job_title?: string | null
          current_position?: string | null
          default_tenant_id?: string | null
          degree_code?: string | null
          degree_program?: string | null
          department_id?: string | null
          email: string
          expected_graduation_year?: number | null
          first_name?: string | null
          full_name?: string | null
          graduation_year?: number | null
          headline?: string | null
          id: string
          industry?: string | null
          is_active?: boolean | null
          is_available_for_mentorship?: boolean
          is_deleted?: boolean
          is_private?: boolean
          is_profile_complete?: boolean | null
          last_name?: string | null
          lifecycle_status?: string
          linkedin_url?: string | null
          location?: string | null
          mentorship_topics?: string[] | null
          onboarding_completed?: boolean
          onboarding_completed_at?: string | null
          onboarding_skipped?: boolean
          phone?: string | null
          phone_number?: string | null
          profile_visibility?: string
          resume_url?: string | null
          searchable_in_directory?: boolean
          show_contact_info?: boolean
          show_email?: boolean
          show_in_directory?: boolean
          show_phone?: boolean
          tenant_id: string
          twitter_url?: string | null
          updated_at?: string
          wants_job_alerts?: boolean
          website_url?: string | null
          whatsapp_connected_at?: string | null
          whatsapp_phone?: string | null
        }
        Update: {
          about?: string | null
          avatar_url?: string | null
          bio?: string | null
          company_name?: string | null
          company_size?: string | null
          company_website?: string | null
          created_at?: string
          current_job_title?: string | null
          current_position?: string | null
          default_tenant_id?: string | null
          degree_code?: string | null
          degree_program?: string | null
          department_id?: string | null
          email?: string
          expected_graduation_year?: number | null
          first_name?: string | null
          full_name?: string | null
          graduation_year?: number | null
          headline?: string | null
          id?: string
          industry?: string | null
          is_active?: boolean | null
          is_available_for_mentorship?: boolean
          is_deleted?: boolean
          is_private?: boolean
          is_profile_complete?: boolean | null
          last_name?: string | null
          lifecycle_status?: string
          linkedin_url?: string | null
          location?: string | null
          mentorship_topics?: string[] | null
          onboarding_completed?: boolean
          onboarding_completed_at?: string | null
          onboarding_skipped?: boolean
          phone?: string | null
          phone_number?: string | null
          profile_visibility?: string
          resume_url?: string | null
          searchable_in_directory?: boolean
          show_contact_info?: boolean
          show_email?: boolean
          show_in_directory?: boolean
          show_phone?: boolean
          tenant_id?: string
          twitter_url?: string | null
          updated_at?: string
          wants_job_alerts?: boolean
          website_url?: string | null
          whatsapp_connected_at?: string | null
          whatsapp_phone?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "profiles_default_tenant_id_fkey"
            columns: ["default_tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "profiles_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      programs: {
        Row: {
          created_at: string
          created_by: string | null
          description: string | null
          ends_at: string | null
          id: string
          name: string
          program_type: string
          starts_at: string | null
          status: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          created_by?: string | null
          description?: string | null
          ends_at?: string | null
          id?: string
          name: string
          program_type?: string
          starts_at?: string | null
          status?: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          created_by?: string | null
          description?: string | null
          ends_at?: string | null
          id?: string
          name?: string
          program_type?: string
          starts_at?: string | null
          status?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "programs_created_by_fkey"
            columns: ["created_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "programs_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      push_mock_outbox: {
        Row: {
          body: string | null
          created_at: string
          id: string
          status: string
          tenant_id: string
          title: string | null
          token: string | null
          user_id: string | null
        }
        Insert: {
          body?: string | null
          created_at?: string
          id?: string
          status?: string
          tenant_id: string
          title?: string | null
          token?: string | null
          user_id?: string | null
        }
        Update: {
          body?: string | null
          created_at?: string
          id?: string
          status?: string
          tenant_id?: string
          title?: string | null
          token?: string | null
          user_id?: string | null
        }
        Relationships: []
      }
      push_tokens: {
        Row: {
          created_at: string
          device_id: string | null
          device_type: string | null
          id: string
          is_active: boolean
          last_used_at: string | null
          tenant_id: string
          token: string
          updated_at: string
          user_id: string
        }
        Insert: {
          created_at?: string
          device_id?: string | null
          device_type?: string | null
          id?: string
          is_active?: boolean
          last_used_at?: string | null
          tenant_id: string
          token: string
          updated_at?: string
          user_id: string
        }
        Update: {
          created_at?: string
          device_id?: string | null
          device_type?: string | null
          id?: string
          is_active?: boolean
          last_used_at?: string | null
          tenant_id?: string
          token?: string
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "push_tokens_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "push_tokens_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      rate_limit_buckets: {
        Row: {
          action: string
          created_at: string
          id: string
          last_refill: string
          tenant_id: string
          tokens: number
          user_id: string
        }
        Insert: {
          action: string
          created_at?: string
          id?: string
          last_refill?: string
          tenant_id: string
          tokens: number
          user_id: string
        }
        Update: {
          action?: string
          created_at?: string
          id?: string
          last_refill?: string
          tenant_id?: string
          tokens?: number
          user_id?: string
        }
        Relationships: []
      }
      rate_limits: {
        Row: {
          action_code: string
          created_at: string
          hit_count: number
          id: string
          max_hits: number
          tenant_id: string
          updated_at: string
          user_id: string
          window_end: string
          window_start: string
        }
        Insert: {
          action_code: string
          created_at?: string
          hit_count?: number
          id?: string
          max_hits: number
          tenant_id: string
          updated_at?: string
          user_id: string
          window_end: string
          window_start: string
        }
        Update: {
          action_code?: string
          created_at?: string
          hit_count?: number
          id?: string
          max_hits?: number
          tenant_id?: string
          updated_at?: string
          user_id?: string
          window_end?: string
          window_start?: string
        }
        Relationships: [
          {
            foreignKeyName: "rate_limits_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "rate_limits_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      registration_rate_limits: {
        Row: {
          attempt_count: number | null
          email_lower: string
          first_attempt_at: string | null
          id: string
          ip_address: unknown
          last_attempt_at: string | null
          tenant_id: string
        }
        Insert: {
          attempt_count?: number | null
          email_lower: string
          first_attempt_at?: string | null
          id?: string
          ip_address: unknown
          last_attempt_at?: string | null
          tenant_id: string
        }
        Update: {
          attempt_count?: number | null
          email_lower?: string
          first_attempt_at?: string | null
          id?: string
          ip_address?: unknown
          last_attempt_at?: string | null
          tenant_id?: string
        }
        Relationships: []
      }
      reported_messages: {
        Row: {
          created_at: string
          details: string | null
          id: string
          message_id: string
          reason: string
          reporter_id: string
          resolution_notes: string | null
          resolved_at: string | null
          resolved_by: string | null
          status: string
          tenant_id: string
          thread_id: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          details?: string | null
          id?: string
          message_id: string
          reason: string
          reporter_id: string
          resolution_notes?: string | null
          resolved_at?: string | null
          resolved_by?: string | null
          status?: string
          tenant_id: string
          thread_id: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          details?: string | null
          id?: string
          message_id?: string
          reason?: string
          reporter_id?: string
          resolution_notes?: string | null
          resolved_at?: string | null
          resolved_by?: string | null
          status?: string
          tenant_id?: string
          thread_id?: string
          updated_at?: string
        }
        Relationships: []
      }
      resources: {
        Row: {
          created_at: string
          created_by: string | null
          description: string | null
          id: string
          is_approved: boolean
          resource_type: string
          tenant_id: string
          title: string
          url: string | null
        }
        Insert: {
          created_at?: string
          created_by?: string | null
          description?: string | null
          id?: string
          is_approved?: boolean
          resource_type: string
          tenant_id: string
          title: string
          url?: string | null
        }
        Update: {
          created_at?: string
          created_by?: string | null
          description?: string | null
          id?: string
          is_approved?: boolean
          resource_type?: string
          tenant_id?: string
          title?: string
          url?: string | null
        }
        Relationships: []
      }
      resume_profiles: {
        Row: {
          created_at: string
          education: Json
          experience: Json
          id: string
          profile_summary: string | null
          resume_id: string
          skills: Json
          tenant_id: string
          updated_at: string
          user_id: string
          visibility: string
        }
        Insert: {
          created_at?: string
          education?: Json
          experience?: Json
          id?: string
          profile_summary?: string | null
          resume_id: string
          skills?: Json
          tenant_id: string
          updated_at?: string
          user_id: string
          visibility?: string
        }
        Update: {
          created_at?: string
          education?: Json
          experience?: Json
          id?: string
          profile_summary?: string | null
          resume_id?: string
          skills?: Json
          tenant_id?: string
          updated_at?: string
          user_id?: string
          visibility?: string
        }
        Relationships: [
          {
            foreignKeyName: "resume_profiles_resume_id_fkey"
            columns: ["resume_id"]
            isOneToOne: false
            referencedRelation: "user_resumes"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "resume_profiles_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      retention_policies: {
        Row: {
          created_at: string
          deletion_action: string
          id: string
          is_active: boolean
          legal_basis: string | null
          module: string
          retention_period: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          deletion_action: string
          id?: string
          is_active?: boolean
          legal_basis?: string | null
          module: string
          retention_period: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          deletion_action?: string
          id?: string
          is_active?: boolean
          legal_basis?: string | null
          module?: string
          retention_period?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: []
      }
      revoked_sessions: {
        Row: {
          created_at: string | null
          id: string
          revoked_at: string | null
          session_id: string | null
          user_id: string | null
        }
        Insert: {
          created_at?: string | null
          id?: string
          revoked_at?: string | null
          session_id?: string | null
          user_id?: string | null
        }
        Update: {
          created_at?: string | null
          id?: string
          revoked_at?: string | null
          session_id?: string | null
          user_id?: string | null
        }
        Relationships: []
      }
      role_catalog: {
        Row: {
          created_at: string
          description: string | null
          display_name: string
          id: string
          is_persona: boolean
          is_platform_role: boolean
          is_tenant_role: boolean
          layer: string
          name: string
          priority: number
          updated_at: string
        }
        Insert: {
          created_at?: string
          description?: string | null
          display_name: string
          id?: string
          is_persona?: boolean
          is_platform_role?: boolean
          is_tenant_role?: boolean
          layer: string
          name: string
          priority?: number
          updated_at?: string
        }
        Update: {
          created_at?: string
          description?: string | null
          display_name?: string
          id?: string
          is_persona?: boolean
          is_platform_role?: boolean
          is_tenant_role?: boolean
          layer?: string
          name?: string
          priority?: number
          updated_at?: string
        }
        Relationships: []
      }
      role_permissions: {
        Row: {
          created_at: string
          id: string
          permission_id: string
          role_id: string
          tenant_id: string
        }
        Insert: {
          created_at?: string
          id?: string
          permission_id: string
          role_id: string
          tenant_id: string
        }
        Update: {
          created_at?: string
          id?: string
          permission_id?: string
          role_id?: string
          tenant_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "role_permissions_permission_id_fkey"
            columns: ["permission_id"]
            isOneToOne: false
            referencedRelation: "permission_catalog"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "role_permissions_role_id_fkey"
            columns: ["role_id"]
            isOneToOne: false
            referencedRelation: "role_catalog"
            referencedColumns: ["id"]
          },
        ]
      }
      security_events: {
        Row: {
          created_at: string
          details: Json | null
          event_type: string
          id: string
          severity: string
          tenant_id: string
          user_id: string | null
        }
        Insert: {
          created_at?: string
          details?: Json | null
          event_type: string
          id?: string
          severity?: string
          tenant_id?: string
          user_id?: string | null
        }
        Update: {
          created_at?: string
          details?: Json | null
          event_type?: string
          id?: string
          severity?: string
          tenant_id?: string
          user_id?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "security_events_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "security_events_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      security_question_attempts: {
        Row: {
          attempt_type: string
          created_at: string
          email: string
          id: string
          ip_address: string | null
          success: boolean
          tenant_id: string
        }
        Insert: {
          attempt_type: string
          created_at?: string
          email: string
          id?: string
          ip_address?: string | null
          success?: boolean
          tenant_id: string
        }
        Update: {
          attempt_type?: string
          created_at?: string
          email?: string
          id?: string
          ip_address?: string | null
          success?: boolean
          tenant_id?: string
        }
        Relationships: []
      }
      security_questions: {
        Row: {
          answer_hash: string
          created_at: string
          id: string
          profile_id: string
          question: string
          updated_at: string
        }
        Insert: {
          answer_hash: string
          created_at?: string
          id?: string
          profile_id: string
          question: string
          updated_at?: string
        }
        Update: {
          answer_hash?: string
          created_at?: string
          id?: string
          profile_id?: string
          question?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "security_questions_profile_id_fkey"
            columns: ["profile_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      sessions_history: {
        Row: {
          actual_end_time: string | null
          actual_start_time: string | null
          completed_at: string | null
          completed_by: string | null
          completion_reason: string | null
          created_at: string | null
          duration_minutes: number
          id: string
          meeting_url: string | null
          mentee_feedback: string | null
          mentee_feedback_topics: string[] | null
          mentee_id: string
          mentee_rating: number | null
          mentor_feedback: string | null
          mentor_feedback_topics: string[] | null
          mentor_id: string
          mentor_rating: number | null
          mentorship_request_id: string
          preparation_materials: string | null
          scheduled_end_time: string
          scheduled_start_time: string
          session_notes: string | null
          session_status: string
          tenant_id: string
          topics_discussed: string[] | null
          updated_at: string | null
        }
        Insert: {
          actual_end_time?: string | null
          actual_start_time?: string | null
          completed_at?: string | null
          completed_by?: string | null
          completion_reason?: string | null
          created_at?: string | null
          duration_minutes: number
          id?: string
          meeting_url?: string | null
          mentee_feedback?: string | null
          mentee_feedback_topics?: string[] | null
          mentee_id: string
          mentee_rating?: number | null
          mentor_feedback?: string | null
          mentor_feedback_topics?: string[] | null
          mentor_id: string
          mentor_rating?: number | null
          mentorship_request_id: string
          preparation_materials?: string | null
          scheduled_end_time: string
          scheduled_start_time: string
          session_notes?: string | null
          session_status?: string
          tenant_id: string
          topics_discussed?: string[] | null
          updated_at?: string | null
        }
        Update: {
          actual_end_time?: string | null
          actual_start_time?: string | null
          completed_at?: string | null
          completed_by?: string | null
          completion_reason?: string | null
          created_at?: string | null
          duration_minutes?: number
          id?: string
          meeting_url?: string | null
          mentee_feedback?: string | null
          mentee_feedback_topics?: string[] | null
          mentee_id?: string
          mentee_rating?: number | null
          mentor_feedback?: string | null
          mentor_feedback_topics?: string[] | null
          mentor_id?: string
          mentor_rating?: number | null
          mentorship_request_id?: string
          preparation_materials?: string | null
          scheduled_end_time?: string
          scheduled_start_time?: string
          session_notes?: string | null
          session_status?: string
          tenant_id?: string
          topics_discussed?: string[] | null
          updated_at?: string | null
        }
        Relationships: []
      }
      smtp_settings: {
        Row: {
          api_key: string | null
          created_at: string
          created_by: string | null
          daily_limit: number
          from_email: string
          from_name: string | null
          id: string
          is_active: boolean
          metadata: Json | null
          provider_name: string
          rate_limit_per_second: number
          reply_to_email: string | null
          smtp_host: string | null
          smtp_password: string | null
          smtp_port: number | null
          smtp_username: string | null
          tenant_id: string
          updated_at: string
          use_tls: boolean
          webhook_secret: string | null
        }
        Insert: {
          api_key?: string | null
          created_at?: string
          created_by?: string | null
          daily_limit?: number
          from_email: string
          from_name?: string | null
          id?: string
          is_active?: boolean
          metadata?: Json | null
          provider_name: string
          rate_limit_per_second?: number
          reply_to_email?: string | null
          smtp_host?: string | null
          smtp_password?: string | null
          smtp_port?: number | null
          smtp_username?: string | null
          tenant_id?: string
          updated_at?: string
          use_tls?: boolean
          webhook_secret?: string | null
        }
        Update: {
          api_key?: string | null
          created_at?: string
          created_by?: string | null
          daily_limit?: number
          from_email?: string
          from_name?: string | null
          id?: string
          is_active?: boolean
          metadata?: Json | null
          provider_name?: string
          rate_limit_per_second?: number
          reply_to_email?: string | null
          smtp_host?: string | null
          smtp_password?: string | null
          smtp_port?: number | null
          smtp_username?: string | null
          tenant_id?: string
          updated_at?: string
          use_tls?: boolean
          webhook_secret?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "smtp_settings_created_by_fkey"
            columns: ["created_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "smtp_settings_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      social_links: {
        Row: {
          created_at: string
          id: string
          platform: string
          profile_id: string
          tenant_id: string
          updated_at: string
          url: string
          visibility: string
        }
        Insert: {
          created_at?: string
          id?: string
          platform: string
          profile_id: string
          tenant_id: string
          updated_at?: string
          url: string
          visibility?: string
        }
        Update: {
          created_at?: string
          id?: string
          platform?: string
          profile_id?: string
          tenant_id?: string
          updated_at?: string
          url?: string
          visibility?: string
        }
        Relationships: [
          {
            foreignKeyName: "social_links_profile_id_fkey"
            columns: ["profile_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      sso_provider_configs: {
        Row: {
          config: Json
          created_at: string
          domain_hint: string | null
          enabled: boolean
          entity_id: string | null
          id: string
          metadata_url: string | null
          protocol: string
          provider_name: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          config?: Json
          created_at?: string
          domain_hint?: string | null
          enabled?: boolean
          entity_id?: string | null
          id?: string
          metadata_url?: string | null
          protocol: string
          provider_name: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          config?: Json
          created_at?: string
          domain_hint?: string | null
          enabled?: boolean
          entity_id?: string | null
          id?: string
          metadata_url?: string | null
          protocol?: string
          provider_name?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: []
      }
      storage_backup_log: {
        Row: {
          backup_timestamp: string
          bucket_name: string
          created_at: string
          file_id: string | null
          file_name: string
          file_size: number | null
          file_type: string | null
          id: string
          last_modified: string | null
          tenant_id: string
        }
        Insert: {
          backup_timestamp?: string
          bucket_name: string
          created_at?: string
          file_id?: string | null
          file_name: string
          file_size?: number | null
          file_type?: string | null
          id?: string
          last_modified?: string | null
          tenant_id?: string
        }
        Update: {
          backup_timestamp?: string
          bucket_name?: string
          created_at?: string
          file_id?: string | null
          file_name?: string
          file_size?: number | null
          file_type?: string | null
          id?: string
          last_modified?: string | null
          tenant_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "storage_backup_log_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      storage_backup_summaries: {
        Row: {
          backup_timestamp: string
          bucket_count: number | null
          created_at: string
          file_count: number | null
          id: string
          status: string
          tenant_id: string
          total_size_bytes: number | null
        }
        Insert: {
          backup_timestamp?: string
          bucket_count?: number | null
          created_at?: string
          file_count?: number | null
          id?: string
          status?: string
          tenant_id?: string
          total_size_bytes?: number | null
        }
        Update: {
          backup_timestamp?: string
          bucket_count?: number | null
          created_at?: string
          file_count?: number | null
          id?: string
          status?: string
          tenant_id?: string
          total_size_bytes?: number | null
        }
        Relationships: [
          {
            foreignKeyName: "storage_backup_summaries_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      student_placement_profiles: {
        Row: {
          branch: string | null
          cgpa: number | null
          course: string | null
          created_at: string
          graduation_year: number | null
          id: string
          is_active: boolean
          resume_url: string | null
          tenant_id: string
          updated_at: string
          user_id: string
        }
        Insert: {
          branch?: string | null
          cgpa?: number | null
          course?: string | null
          created_at?: string
          graduation_year?: number | null
          id?: string
          is_active?: boolean
          resume_url?: string | null
          tenant_id: string
          updated_at?: string
          user_id: string
        }
        Update: {
          branch?: string | null
          cgpa?: number | null
          course?: string | null
          created_at?: string
          graduation_year?: number | null
          id?: string
          is_active?: boolean
          resume_url?: string | null
          tenant_id?: string
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "student_placement_profiles_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "student_placement_profiles_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      sub_processors: {
        Row: {
          created_at: string
          id: string
          is_active: boolean
          location: string | null
          name: string
          privacy_url: string | null
          purpose: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          id?: string
          is_active?: boolean
          location?: string | null
          name: string
          privacy_url?: string | null
          purpose: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          id?: string
          is_active?: boolean
          location?: string | null
          name?: string
          privacy_url?: string | null
          purpose?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: []
      }
      support_access_sessions: {
        Row: {
          access_reason: string
          approved_by: string | null
          created_at: string
          expires_at: string | null
          id: string
          requested_by: string
          sensitivity_level: string
          starts_at: string | null
          status: Database["public"]["Enums"]["support_session_status_enum"]
          tenant_id: string
        }
        Insert: {
          access_reason: string
          approved_by?: string | null
          created_at?: string
          expires_at?: string | null
          id?: string
          requested_by: string
          sensitivity_level?: string
          starts_at?: string | null
          status?: Database["public"]["Enums"]["support_session_status_enum"]
          tenant_id: string
        }
        Update: {
          access_reason?: string
          approved_by?: string | null
          created_at?: string
          expires_at?: string | null
          id?: string
          requested_by?: string
          sensitivity_level?: string
          starts_at?: string | null
          status?: Database["public"]["Enums"]["support_session_status_enum"]
          tenant_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "support_access_sessions_approved_by_fkey"
            columns: ["approved_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "support_access_sessions_requested_by_fkey"
            columns: ["requested_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "support_access_sessions_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      support_article_feedback: {
        Row: {
          article_id: string | null
          comment: string | null
          created_at: string
          id: string
          rating: string | null
          user_id: string | null
        }
        Insert: {
          article_id?: string | null
          comment?: string | null
          created_at?: string
          id?: string
          rating?: string | null
          user_id?: string | null
        }
        Update: {
          article_id?: string | null
          comment?: string | null
          created_at?: string
          id?: string
          rating?: string | null
          user_id?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "support_article_feedback_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      support_articles: {
        Row: {
          allowed_roles: string[]
          content: string
          created_at: string
          created_by: string | null
          id: string
          is_published: boolean
          module: string | null
          search_vector: unknown
          slug: string
          sort_order: number
          tags: string[]
          tenant_id: string
          title: string
          updated_at: string
          updated_by: string | null
        }
        Insert: {
          allowed_roles?: string[]
          content: string
          created_at?: string
          created_by?: string | null
          id?: string
          is_published?: boolean
          module?: string | null
          search_vector?: unknown
          slug: string
          sort_order?: number
          tags?: string[]
          tenant_id: string
          title: string
          updated_at?: string
          updated_by?: string | null
        }
        Update: {
          allowed_roles?: string[]
          content?: string
          created_at?: string
          created_by?: string | null
          id?: string
          is_published?: boolean
          module?: string | null
          search_vector?: unknown
          slug?: string
          sort_order?: number
          tags?: string[]
          tenant_id?: string
          title?: string
          updated_at?: string
          updated_by?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "support_articles_created_by_fkey"
            columns: ["created_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "support_articles_updated_by_fkey"
            columns: ["updated_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      support_search_logs: {
        Row: {
          clicked_article_id: string | null
          created_at: string
          id: string
          module: string | null
          page: string | null
          query_hash: string | null
          query_redacted: string | null
          results_count: number
          role_at_search: string | null
          tenant_id: string
          user_id: string | null
        }
        Insert: {
          clicked_article_id?: string | null
          created_at?: string
          id?: string
          module?: string | null
          page?: string | null
          query_hash?: string | null
          query_redacted?: string | null
          results_count?: number
          role_at_search?: string | null
          tenant_id: string
          user_id?: string | null
        }
        Update: {
          clicked_article_id?: string | null
          created_at?: string
          id?: string
          module?: string | null
          page?: string | null
          query_hash?: string | null
          query_redacted?: string | null
          results_count?: number
          role_at_search?: string | null
          tenant_id?: string
          user_id?: string | null
        }
        Relationships: []
      }
      support_ticket_messages: {
        Row: {
          author_id: string
          body: string
          created_at: string
          id: string
          is_internal: boolean
          support_ticket_id: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          author_id: string
          body: string
          created_at?: string
          id?: string
          is_internal?: boolean
          support_ticket_id: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          author_id?: string
          body?: string
          created_at?: string
          id?: string
          is_internal?: boolean
          support_ticket_id?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "support_ticket_messages_author_id_fkey"
            columns: ["author_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "support_ticket_messages_support_ticket_id_fkey"
            columns: ["support_ticket_id"]
            isOneToOne: false
            referencedRelation: "support_tickets"
            referencedColumns: ["id"]
          },
        ]
      }
      support_ticket_status_history: {
        Row: {
          changed_by: string
          created_at: string
          id: string
          new_status: string
          old_status: string | null
          reason: string | null
          tenant_id: string
          ticket_id: string
        }
        Insert: {
          changed_by: string
          created_at?: string
          id?: string
          new_status: string
          old_status?: string | null
          reason?: string | null
          tenant_id: string
          ticket_id: string
        }
        Update: {
          changed_by?: string
          created_at?: string
          id?: string
          new_status?: string
          old_status?: string | null
          reason?: string | null
          tenant_id?: string
          ticket_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "support_ticket_status_history_changed_by_fkey"
            columns: ["changed_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "support_ticket_status_history_ticket_id_fkey"
            columns: ["ticket_id"]
            isOneToOne: false
            referencedRelation: "support_tickets"
            referencedColumns: ["id"]
          },
        ]
      }
      support_tickets: {
        Row: {
          assignee_id: string | null
          category: string | null
          closed_at: string | null
          created_at: string
          description: string | null
          id: string
          priority: Database["public"]["Enums"]["support_ticket_priority_enum"]
          requester_id: string
          resolved_at: string | null
          source: string | null
          status: Database["public"]["Enums"]["support_ticket_status_enum"]
          subject: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          assignee_id?: string | null
          category?: string | null
          closed_at?: string | null
          created_at?: string
          description?: string | null
          id?: string
          priority?: Database["public"]["Enums"]["support_ticket_priority_enum"]
          requester_id: string
          resolved_at?: string | null
          source?: string | null
          status?: Database["public"]["Enums"]["support_ticket_status_enum"]
          subject: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          assignee_id?: string | null
          category?: string | null
          closed_at?: string | null
          created_at?: string
          description?: string | null
          id?: string
          priority?: Database["public"]["Enums"]["support_ticket_priority_enum"]
          requester_id?: string
          resolved_at?: string | null
          source?: string | null
          status?: Database["public"]["Enums"]["support_ticket_status_enum"]
          subject?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "support_tickets_assignee_id_fkey"
            columns: ["assignee_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "support_tickets_requester_id_fkey"
            columns: ["requester_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "support_tickets_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      system_alerts: {
        Row: {
          alert_type: string
          created_at: string | null
          id: string
          is_resolved: boolean | null
          message: string
          metadata: Json | null
          resolved_at: string | null
          resolved_by: string | null
          tenant_id: string
          title: string
        }
        Insert: {
          alert_type: string
          created_at?: string | null
          id?: string
          is_resolved?: boolean | null
          message: string
          metadata?: Json | null
          resolved_at?: string | null
          resolved_by?: string | null
          tenant_id: string
          title: string
        }
        Update: {
          alert_type?: string
          created_at?: string | null
          id?: string
          is_resolved?: boolean | null
          message?: string
          metadata?: Json | null
          resolved_at?: string | null
          resolved_by?: string | null
          tenant_id?: string
          title?: string
        }
        Relationships: []
      }
      system_analytics: {
        Row: {
          id: string
          metric_name: string
          metric_type: string | null
          metric_value: number | null
          recorded_at: string | null
          tags: Json | null
          tenant_id: string
        }
        Insert: {
          id?: string
          metric_name: string
          metric_type?: string | null
          metric_value?: number | null
          recorded_at?: string | null
          tags?: Json | null
          tenant_id: string
        }
        Update: {
          id?: string
          metric_name?: string
          metric_type?: string | null
          metric_value?: number | null
          recorded_at?: string | null
          tags?: Json | null
          tenant_id?: string
        }
        Relationships: []
      }
      telegram_verification_tokens: {
        Row: {
          created_at: string | null
          expires_at: string | null
          token: string
          user_id: string
        }
        Insert: {
          created_at?: string | null
          expires_at?: string | null
          token?: string
          user_id: string
        }
        Update: {
          created_at?: string | null
          expires_at?: string | null
          token?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "telegram_verification_tokens_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      template_approvals: {
        Row: {
          approved_by: string | null
          created_at: string
          id: string
          notes: string | null
          requested_by: string | null
          status: string
          template_pack_id: string
          tenant_id: string
          updated_at: string
        }
        Insert: {
          approved_by?: string | null
          created_at?: string
          id?: string
          notes?: string | null
          requested_by?: string | null
          status?: string
          template_pack_id: string
          tenant_id: string
          updated_at?: string
        }
        Update: {
          approved_by?: string | null
          created_at?: string
          id?: string
          notes?: string | null
          requested_by?: string | null
          status?: string
          template_pack_id?: string
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "template_approvals_approved_by_fkey"
            columns: ["approved_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "template_approvals_requested_by_fkey"
            columns: ["requested_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "template_approvals_template_pack_id_fkey"
            columns: ["template_pack_id"]
            isOneToOne: false
            referencedRelation: "template_packs"
            referencedColumns: ["id"]
          },
        ]
      }
      template_pack_items: {
        Row: {
          created_at: string
          id: string
          is_active: boolean
          module_template_id: string
          sort_order: number
          template_pack_id: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          id?: string
          is_active?: boolean
          module_template_id: string
          sort_order?: number
          template_pack_id: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          id?: string
          is_active?: boolean
          module_template_id?: string
          sort_order?: number
          template_pack_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "template_pack_items_module_template_id_fkey"
            columns: ["module_template_id"]
            isOneToOne: false
            referencedRelation: "module_templates"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "template_pack_items_template_pack_id_fkey"
            columns: ["template_pack_id"]
            isOneToOne: false
            referencedRelation: "template_packs"
            referencedColumns: ["id"]
          },
        ]
      }
      template_packs: {
        Row: {
          code: string
          created_at: string
          description: string | null
          id: string
          is_active: boolean
          is_public: boolean
          name: string
          updated_at: string
        }
        Insert: {
          code: string
          created_at?: string
          description?: string | null
          id?: string
          is_active?: boolean
          is_public?: boolean
          name: string
          updated_at?: string
        }
        Update: {
          code?: string
          created_at?: string
          description?: string | null
          id?: string
          is_active?: boolean
          is_public?: boolean
          name?: string
          updated_at?: string
        }
        Relationships: []
      }
      tenant_customizations: {
        Row: {
          catalog_record_id: string
          catalog_table: string
          created_at: string
          created_by: string | null
          id: string
          is_active: boolean
          override_data: Json
          tenant_id: string
          updated_at: string
        }
        Insert: {
          catalog_record_id: string
          catalog_table: string
          created_at?: string
          created_by?: string | null
          id?: string
          is_active?: boolean
          override_data?: Json
          tenant_id: string
          updated_at?: string
        }
        Update: {
          catalog_record_id?: string
          catalog_table?: string
          created_at?: string
          created_by?: string | null
          id?: string
          is_active?: boolean
          override_data?: Json
          tenant_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "tenant_customizations_created_by_fkey"
            columns: ["created_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "tenant_customizations_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      tenant_entitlements: {
        Row: {
          configured_at: string
          configured_by: string | null
          expires_at: string | null
          id: string
          is_active: boolean
          package_id: string | null
          source: string
          starts_at: string | null
          tenant_id: string
        }
        Insert: {
          configured_at?: string
          configured_by?: string | null
          expires_at?: string | null
          id?: string
          is_active?: boolean
          package_id?: string | null
          source?: string
          starts_at?: string | null
          tenant_id: string
        }
        Update: {
          configured_at?: string
          configured_by?: string | null
          expires_at?: string | null
          id?: string
          is_active?: boolean
          package_id?: string | null
          source?: string
          starts_at?: string | null
          tenant_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "tenant_entitlements_configured_by_fkey"
            columns: ["configured_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "tenant_entitlements_package_id_fkey"
            columns: ["package_id"]
            isOneToOne: false
            referencedRelation: "packages"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "tenant_entitlements_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      tenant_feature_flags: {
        Row: {
          created_at: string
          enabled: boolean
          flag_key: string
          id: string
          overrides_global: boolean
          tenant_id: string
        }
        Insert: {
          created_at?: string
          enabled?: boolean
          flag_key: string
          id?: string
          overrides_global?: boolean
          tenant_id: string
        }
        Update: {
          created_at?: string
          enabled?: boolean
          flag_key?: string
          id?: string
          overrides_global?: boolean
          tenant_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "tenant_feature_flags_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      tenant_invitations: {
        Row: {
          created_at: string | null
          email: string | null
          id: string
          invited_by: string | null
          status: string | null
          tenant_id: string
          token: string | null
          updated_at: string | null
        }
        Insert: {
          created_at?: string | null
          email?: string | null
          id?: string
          invited_by?: string | null
          status?: string | null
          tenant_id: string
          token?: string | null
          updated_at?: string | null
        }
        Update: {
          created_at?: string | null
          email?: string | null
          id?: string
          invited_by?: string | null
          status?: string | null
          tenant_id?: string
          token?: string | null
          updated_at?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "tenant_invitations_invited_by_fkey"
            columns: ["invited_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "tenant_invitations_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      tenant_memberships: {
        Row: {
          granted_at: string
          granted_by: string | null
          id: string
          is_active: boolean
          is_default: boolean
          revoked_at: string | null
          revoked_by: string | null
          tenant_id: string
          tenant_role: Database["public"]["Enums"]["tenant_role_enum"]
          user_id: string
        }
        Insert: {
          granted_at?: string
          granted_by?: string | null
          id?: string
          is_active?: boolean
          is_default?: boolean
          revoked_at?: string | null
          revoked_by?: string | null
          tenant_id: string
          tenant_role?: Database["public"]["Enums"]["tenant_role_enum"]
          user_id: string
        }
        Update: {
          granted_at?: string
          granted_by?: string | null
          id?: string
          is_active?: boolean
          is_default?: boolean
          revoked_at?: string | null
          revoked_by?: string | null
          tenant_id?: string
          tenant_role?: Database["public"]["Enums"]["tenant_role_enum"]
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "tenant_memberships_granted_by_fkey"
            columns: ["granted_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "tenant_memberships_revoked_by_fkey"
            columns: ["revoked_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "tenant_memberships_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "tenant_memberships_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      tenant_module_entitlements: {
        Row: {
          configured_at: string
          configured_by: string | null
          id: string
          is_enabled: boolean
          module_key: string
          source: string
          tenant_id: string
        }
        Insert: {
          configured_at?: string
          configured_by?: string | null
          id?: string
          is_enabled?: boolean
          module_key: string
          source?: string
          tenant_id: string
        }
        Update: {
          configured_at?: string
          configured_by?: string | null
          id?: string
          is_enabled?: boolean
          module_key?: string
          source?: string
          tenant_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "tenant_module_entitlements_configured_by_fkey"
            columns: ["configured_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "tenant_module_entitlements_module_key_fkey"
            columns: ["module_key"]
            isOneToOne: false
            referencedRelation: "module_catalog"
            referencedColumns: ["module_key"]
          },
          {
            foreignKeyName: "tenant_module_entitlements_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      tenants: {
        Row: {
          activated_at: string | null
          approved_by: string | null
          country_code: string | null
          created_at: string
          created_by: string | null
          display_name: string
          id: string
          legal_name: string
          onboarding_owner_id: string | null
          primary_domain: string | null
          retired_at: string | null
          retirement_approved_by: string | null
          retirement_requested_by: string | null
          slug: string
          status: Database["public"]["Enums"]["tenant_status_enum"]
          tenant_id: string
          timezone: string
          updated_at: string
        }
        Insert: {
          activated_at?: string | null
          approved_by?: string | null
          country_code?: string | null
          created_at?: string
          created_by?: string | null
          display_name: string
          id?: string
          legal_name: string
          onboarding_owner_id?: string | null
          primary_domain?: string | null
          retired_at?: string | null
          retirement_approved_by?: string | null
          retirement_requested_by?: string | null
          slug: string
          status?: Database["public"]["Enums"]["tenant_status_enum"]
          tenant_id: string
          timezone?: string
          updated_at?: string
        }
        Update: {
          activated_at?: string | null
          approved_by?: string | null
          country_code?: string | null
          created_at?: string
          created_by?: string | null
          display_name?: string
          id?: string
          legal_name?: string
          onboarding_owner_id?: string | null
          primary_domain?: string | null
          retired_at?: string | null
          retirement_approved_by?: string | null
          retirement_requested_by?: string | null
          slug?: string
          status?: Database["public"]["Enums"]["tenant_status_enum"]
          tenant_id?: string
          timezone?: string
          updated_at?: string
        }
        Relationships: []
      }
      user_2fa_settings: {
        Row: {
          created_at: string | null
          id: string
          updated_at: string | null
          user_id: string | null
        }
        Insert: {
          created_at?: string | null
          id?: string
          updated_at?: string | null
          user_id?: string | null
        }
        Update: {
          created_at?: string | null
          id?: string
          updated_at?: string | null
          user_id?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "user_2fa_settings_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      user_activity_logs: {
        Row: {
          action: string
          created_at: string | null
          id: string
          ip_address: unknown
          meta: Json | null
          metadata: Json | null
          resource_id: string | null
          resource_type: string | null
          route: string | null
          tenant_id: string
          ua: string | null
          user_agent: string | null
          user_id: string | null
        }
        Insert: {
          action: string
          created_at?: string | null
          id?: string
          ip_address?: unknown
          meta?: Json | null
          metadata?: Json | null
          resource_id?: string | null
          resource_type?: string | null
          route?: string | null
          tenant_id: string
          ua?: string | null
          user_agent?: string | null
          user_id?: string | null
        }
        Update: {
          action?: string
          created_at?: string | null
          id?: string
          ip_address?: unknown
          meta?: Json | null
          metadata?: Json | null
          resource_id?: string | null
          resource_type?: string | null
          route?: string | null
          tenant_id?: string
          ua?: string | null
          user_agent?: string | null
          user_id?: string | null
        }
        Relationships: []
      }
      user_consents: {
        Row: {
          consent_given: boolean
          consent_text_hash: string | null
          consent_type: string
          granted_at: string
          id: string
          ip_hash: string | null
          revoked_at: string | null
          tenant_id: string
          user_agent_hash: string | null
          user_id: string
        }
        Insert: {
          consent_given: boolean
          consent_text_hash?: string | null
          consent_type: string
          granted_at?: string
          id?: string
          ip_hash?: string | null
          revoked_at?: string | null
          tenant_id: string
          user_agent_hash?: string | null
          user_id: string
        }
        Update: {
          consent_given?: boolean
          consent_text_hash?: string | null
          consent_type?: string
          granted_at?: string
          id?: string
          ip_hash?: string | null
          revoked_at?: string | null
          tenant_id?: string
          user_agent_hash?: string | null
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "user_consents_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "user_consents_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      user_data_deletion_requests: {
        Row: {
          completed_at: string | null
          confirmation_sent_at: string | null
          created_at: string | null
          grace_period_ends_at: string | null
          id: string
          reason: string | null
          request_timestamp: string | null
          status: string | null
          tenant_id: string
          user_id: string
        }
        Insert: {
          completed_at?: string | null
          confirmation_sent_at?: string | null
          created_at?: string | null
          grace_period_ends_at?: string | null
          id?: string
          reason?: string | null
          request_timestamp?: string | null
          status?: string | null
          tenant_id: string
          user_id: string
        }
        Update: {
          completed_at?: string | null
          confirmation_sent_at?: string | null
          created_at?: string | null
          grace_period_ends_at?: string | null
          id?: string
          reason?: string | null
          request_timestamp?: string | null
          status?: string | null
          tenant_id?: string
          user_id?: string
        }
        Relationships: []
      }
      user_data_exports: {
        Row: {
          completed_at: string | null
          download_link: string | null
          expires_at: string | null
          expiry_date: string | null
          export_status: string | null
          file_path: string | null
          file_size: number | null
          file_size_bytes: number | null
          id: string
          metadata: Json | null
          processing_completed_at: string | null
          processing_started_at: string | null
          requested_at: string | null
          status: string | null
          storage_path: string | null
          user_id: string
        }
        Insert: {
          completed_at?: string | null
          download_link?: string | null
          expires_at?: string | null
          expiry_date?: string | null
          export_status?: string | null
          file_path?: string | null
          file_size?: number | null
          file_size_bytes?: number | null
          id?: string
          metadata?: Json | null
          processing_completed_at?: string | null
          processing_started_at?: string | null
          requested_at?: string | null
          status?: string | null
          storage_path?: string | null
          user_id: string
        }
        Update: {
          completed_at?: string | null
          download_link?: string | null
          expires_at?: string | null
          expiry_date?: string | null
          export_status?: string | null
          file_path?: string | null
          file_size?: number | null
          file_size_bytes?: number | null
          id?: string
          metadata?: Json | null
          processing_completed_at?: string | null
          processing_started_at?: string | null
          requested_at?: string | null
          status?: string | null
          storage_path?: string | null
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "user_data_exports_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      user_feedback: {
        Row: {
          created_at: string | null
          description: string
          feedback_type: string
          id: string
          page: string
          screenshot_url: string | null
          status: string
          tenant_id: string
          user_id: string | null
        }
        Insert: {
          created_at?: string | null
          description: string
          feedback_type: string
          id?: string
          page: string
          screenshot_url?: string | null
          status?: string
          tenant_id: string
          user_id?: string | null
        }
        Update: {
          created_at?: string | null
          description?: string
          feedback_type?: string
          id?: string
          page?: string
          screenshot_url?: string | null
          status?: string
          tenant_id?: string
          user_id?: string | null
        }
        Relationships: []
      }
      user_rate_limits: {
        Row: {
          action_type: string
          id: string
          last_request: string
          request_count: number | null
          tenant_id: string
          user_id: string
          window_start: string
        }
        Insert: {
          action_type: string
          id?: string
          last_request?: string
          request_count?: number | null
          tenant_id: string
          user_id: string
          window_start?: string
        }
        Update: {
          action_type?: string
          id?: string
          last_request?: string
          request_count?: number | null
          tenant_id?: string
          user_id?: string
          window_start?: string
        }
        Relationships: []
      }
      user_resumes: {
        Row: {
          created_at: string
          file_name: string | null
          file_url: string | null
          id: string
          is_default: boolean
          parsed_text: string | null
          tenant_id: string
          updated_at: string
          user_id: string
          visibility: string
        }
        Insert: {
          created_at?: string
          file_name?: string | null
          file_url?: string | null
          id?: string
          is_default?: boolean
          parsed_text?: string | null
          tenant_id: string
          updated_at?: string
          user_id: string
          visibility?: string
        }
        Update: {
          created_at?: string
          file_name?: string | null
          file_url?: string | null
          id?: string
          is_default?: boolean
          parsed_text?: string | null
          tenant_id?: string
          updated_at?: string
          user_id?: string
          visibility?: string
        }
        Relationships: [
          {
            foreignKeyName: "user_resumes_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      user_warnings: {
        Row: {
          created_at: string | null
          id: string
          updated_at: string | null
          user_id: string | null
          warned_by: string | null
        }
        Insert: {
          created_at?: string | null
          id?: string
          updated_at?: string | null
          user_id?: string | null
          warned_by?: string | null
        }
        Update: {
          created_at?: string | null
          id?: string
          updated_at?: string | null
          user_id?: string | null
          warned_by?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "user_warnings_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "user_warnings_warned_by_fkey"
            columns: ["warned_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      whatsapp_mock_outbox: {
        Row: {
          context: Json | null
          created_at: string
          id: string
          phone: string | null
          status: string
          template_key: string | null
          tenant_id: string
          user_id: string | null
        }
        Insert: {
          context?: Json | null
          created_at?: string
          id?: string
          phone?: string | null
          status?: string
          template_key?: string | null
          tenant_id: string
          user_id?: string | null
        }
        Update: {
          context?: Json | null
          created_at?: string
          id?: string
          phone?: string | null
          status?: string
          template_key?: string | null
          tenant_id?: string
          user_id?: string | null
        }
        Relationships: []
      }
      whatsapp_webhook_log: {
        Row: {
          created_at: string
          id: string
          processed: boolean
          raw_payload: Json
          received_at: string
          tenant_id: string
          webhook_event_id: string
        }
        Insert: {
          created_at?: string
          id?: string
          processed?: boolean
          raw_payload?: Json
          received_at?: string
          tenant_id?: string
          webhook_event_id: string
        }
        Update: {
          created_at?: string
          id?: string
          processed?: boolean
          raw_payload?: Json
          received_at?: string
          tenant_id?: string
          webhook_event_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "whatsapp_webhook_log_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
    }
    Views: {
      activity_events: {
        Row: {
          action_code: string | null
          action_label: string | null
          actor_id: string | null
          actor_role: Database["public"]["Enums"]["platform_role_enum"] | null
          created_at: string | null
          entity_id: string | null
          entity_name: string | null
          entity_type: string | null
          id: string | null
          idempotency_key: string | null
          impact: Json | null
          ip_address: unknown
          metadata: Json | null
          new_values: Json | null
          old_values: Json | null
          route: string | null
          scope_type:
            | Database["public"]["Enums"]["audit_scope_type_enum"]
            | null
          source: string | null
          tenant_id: string | null
          user_agent: string | null
        }
        Insert: {
          action_code?: string | null
          action_label?: string | null
          actor_id?: string | null
          actor_role?: Database["public"]["Enums"]["platform_role_enum"] | null
          created_at?: string | null
          entity_id?: string | null
          entity_name?: never
          entity_type?: string | null
          id?: string | null
          idempotency_key?: never
          impact?: never
          ip_address?: never
          metadata?: Json | null
          new_values?: Json | null
          old_values?: Json | null
          route?: string | null
          scope_type?:
            | Database["public"]["Enums"]["audit_scope_type_enum"]
            | null
          source?: never
          tenant_id?: string | null
          user_agent?: string | null
        }
        Update: {
          action_code?: string | null
          action_label?: string | null
          actor_id?: string | null
          actor_role?: Database["public"]["Enums"]["platform_role_enum"] | null
          created_at?: string | null
          entity_id?: string | null
          entity_name?: never
          entity_type?: string | null
          id?: string | null
          idempotency_key?: never
          impact?: never
          ip_address?: never
          metadata?: Json | null
          new_values?: Json | null
          old_values?: Json | null
          route?: string | null
          scope_type?:
            | Database["public"]["Enums"]["audit_scope_type_enum"]
            | null
          source?: never
          tenant_id?: string | null
          user_agent?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "audit_events_actor_id_fkey"
            columns: ["actor_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "audit_events_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
      bell_notifications: {
        Row: {
          created_at: string | null
          id: string | null
          is_read: boolean | null
          link: string | null
          message: string | null
          metadata: Json | null
          read_at: string | null
          recipient_id: string | null
          title: string | null
          type: string | null
        }
        Insert: {
          created_at?: string | null
          id?: string | null
          is_read?: boolean | null
          link?: never
          message?: string | null
          metadata?: Json | null
          read_at?: string | null
          recipient_id?: string | null
          title?: string | null
          type?: string | null
        }
        Update: {
          created_at?: string | null
          id?: string | null
          is_read?: boolean | null
          link?: never
          message?: string | null
          metadata?: Json | null
          read_at?: string | null
          recipient_id?: string | null
          title?: string | null
          type?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "notifications_user_id_fkey"
            columns: ["recipient_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      legacy_support_ticket_status_history: {
        Row: {
          action_code: string | null
          actor_id: string | null
          actor_platform_role:
            | Database["public"]["Enums"]["platform_role_enum"]
            | null
          actor_tenant_role:
            | Database["public"]["Enums"]["tenant_role_enum"]
            | null
          after_data: Json | null
          before_data: Json | null
          created_at: string | null
          id: string | null
          metadata: Json | null
          new_status: string | null
          old_status: string | null
          support_ticket_id: string | null
          tenant_id: string | null
        }
        Insert: {
          action_code?: string | null
          actor_id?: string | null
          actor_platform_role?:
            | Database["public"]["Enums"]["platform_role_enum"]
            | null
          actor_tenant_role?:
            | Database["public"]["Enums"]["tenant_role_enum"]
            | null
          after_data?: Json | null
          before_data?: Json | null
          created_at?: string | null
          id?: string | null
          metadata?: Json | null
          new_status?: never
          old_status?: never
          support_ticket_id?: string | null
          tenant_id?: string | null
        }
        Update: {
          action_code?: string | null
          actor_id?: string | null
          actor_platform_role?:
            | Database["public"]["Enums"]["platform_role_enum"]
            | null
          actor_tenant_role?:
            | Database["public"]["Enums"]["tenant_role_enum"]
            | null
          after_data?: Json | null
          before_data?: Json | null
          created_at?: string | null
          id?: string | null
          metadata?: Json | null
          new_status?: never
          old_status?: never
          support_ticket_id?: string | null
          tenant_id?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "audit_events_actor_id_fkey"
            columns: ["actor_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "audit_events_tenant_id_fkey"
            columns: ["tenant_id"]
            isOneToOne: false
            referencedRelation: "tenants"
            referencedColumns: ["id"]
          },
        ]
      }
    }
    Functions: {
      _event_tenant_id: { Args: { p_event_id: string }; Returns: string }
      _group_tenant_id: { Args: { p_group_id: string }; Returns: string }
      _is_admin: { Args: { uid: string }; Returns: boolean }
      _is_group_member: { Args: { p_group_id: string }; Returns: boolean }
      _is_networking_group_member: {
        Args: { p_networking_group_id: string }
        Returns: boolean
      }
      _profile_tenant_id: { Args: { p_profile_id: string }; Returns: string }
      accept_group_invite: {
        Args: { p_group_id?: string; p_invite_id?: string }
        Returns: string
      }
      admin_delete_user_rpc: { Args: { target: string }; Returns: Json }
      admin_review_group: {
        Args: { p_action: string; p_group_id: string; p_notes?: string }
        Returns: undefined
      }
      admin_set_job_approval: {
        Args: {
          p_approved: boolean
          p_job_id: string
          p_reason?: string
          p_rejected?: boolean
        }
        Returns: undefined
      }
      admin_warn_user: {
        Args: {
          p_group_id?: string
          p_reason: string
          p_report_id?: string
          p_target_user_id: string
        }
        Returns: Json
      }
      app_can_manage_job_applications: {
        Args: { p_job_id: string; p_user_id?: string }
        Returns: boolean
      }
      app_is_admin_of: { Args: { p_user: string }; Returns: boolean }
      app_profile_is_rejected: { Args: never; Returns: boolean }
      app_role_of: { Args: { p_user_id?: string }; Returns: string }
      approve_group: { Args: { p_group_id: string }; Returns: undefined }
      approve_group_member: {
        Args: { p_group_id: string; p_user_id: string }
        Returns: undefined
      }
      archive_group: {
        Args: { p_archived?: boolean; p_group_id: string }
        Returns: undefined
      }
      assign_platform_role: {
        Args: {
          p_assigned_tenant_id?: string
          p_new_role: Database["public"]["Enums"]["platform_role_enum"]
          p_reason?: string
          p_target_user_id: string
        }
        Returns: undefined
      }
      assign_tenant_role: {
        Args: {
          p_new_role: Database["public"]["Enums"]["tenant_role_enum"]
          p_reason?: string
          p_target_user_id: string
          p_tenant_id: string
        }
        Returns: undefined
      }
      can_access_feature: {
        Args: { p_action?: string; p_feature_key: string; p_tenant_id: string }
        Returns: boolean
      }
      can_assign_tenant_role: {
        Args: { p_target_role: string; p_tenant_id: string }
        Returns: boolean
      }
      can_manage_group: {
        Args: { p_group_id: string; p_user_id?: string }
        Returns: boolean
      }
      can_manage_platform_role: {
        Args: { p_target_role: string }
        Returns: boolean
      }
      cancel_group_invite: { Args: { p_invite_id: string }; Returns: string }
      cancel_group_join_request: {
        Args: { p_group_id: string }
        Returns: undefined
      }
      check_news_comment_rate_limit: {
        Args: { p_user_id?: string }
        Returns: boolean
      }
      check_notification_rate_limit: {
        Args: {
          p_channel: string
          p_max_per_hour?: number
          p_notification_type: string
          p_recipient_id: string
        }
        Returns: number
      }
      check_notification_rate_limit_v2: {
        Args: {
          p_channel: string
          p_max_per_day?: number
          p_max_per_hour?: number
          p_notification_type: string
          p_recipient_id: string
          p_severity?: string
        }
        Returns: boolean
      }
      check_rate_limit: {
        Args: {
          p_action: string
          p_max_tokens: number
          p_refill_interval_seconds?: number
          p_user_id: string
        }
        Returns: Json
      }
      check_rate_limit_db:
        | {
            Args: {
              p_action: string
              p_max_tokens: number
              p_refill_seconds: number
              p_user_id: string
            }
            Returns: {
              allowed: boolean
              remaining: number
              reset_at: string
            }[]
          }
        | {
            Args: {
              p_action: string
              p_max_tokens: number
              p_refill_seconds: number
              p_user_id: string
            }
            Returns: {
              allowed: boolean
              remaining: number
              reset_at: string
            }[]
          }
      confirm_campaign_contribution: {
        Args: { p_contribution_id: string }
        Returns: {
          amount: number
          campaign_id: string
          contributor_id: string
          created_at: string | null
          currency: string
          donor_note: string | null
          id: string
          is_anonymous: boolean | null
          proof_reference: string | null
          proof_upload_url: string | null
          status: Database["public"]["Enums"]["contribution_status"] | null
          submitted_at: string | null
          tenant_id: string
          updated_at: string | null
          verification_notes: string | null
          verified_at: string | null
          verified_by: string | null
        }
        SetofOptions: {
          from: "*"
          to: "campaign_contributions"
          isOneToOne: true
          isSetofReturn: false
        }
      }
      create_group_and_add_admin: {
        Args: {
          group_description: string
          group_is_private: boolean
          group_name: string
          group_tags: string[]
        }
        Returns: string
      }
      create_group_notification: {
        Args: {
          p_group_id?: string
          p_link?: string
          p_message: string
          p_metadata?: Json
          p_recipient_id: string
          p_title: string
          p_type: string
        }
        Returns: string
      }
      create_group_notification_once: {
        Args: {
          p_dedupe_seconds?: number
          p_group_id: string
          p_link: string
          p_message: string
          p_subject_user_id: string
          p_target_profile_id: string
          p_title: string
          p_type: string
        }
        Returns: undefined
      }
      current_tenant_id: { Args: never; Returns: string }
      delete_group_secure: { Args: { p_group_id: string }; Returns: undefined }
      detect_security_anomalies: {
        Args: never
        Returns: {
          anomaly_type: string
          details: Json
          score: number
          user_id: string
        }[]
      }
      fc_has_active_support_access: {
        Args: {
          p_required_sensitivity?: string
          p_tenant_id: string
          p_user_id?: string
        }
        Returns: boolean
      }
      fc_is_conversation_admin: {
        Args: { p_conversation_id: string }
        Returns: boolean
      }
      fc_is_conversation_participant: {
        Args: { p_conversation_id: string }
        Returns: boolean
      }
      fc_is_dm_participant: {
        Args: { p_dm_thread_id: string }
        Returns: boolean
      }
      fc_is_employer: { Args: never; Returns: boolean }
      fc_is_employer_approved: {
        Args: { p_user_id?: string }
        Returns: boolean
      }
      fc_is_fully_approved: { Args: { p_user_id?: string }; Returns: boolean }
      fc_is_mentee_profile_owner: {
        Args: { p_profile_id: string }
        Returns: boolean
      }
      fc_is_mentor_profile_owner: {
        Args: { p_profile_id: string }
        Returns: boolean
      }
      fc_is_mentorship_participant: {
        Args: { p_mentorship_id: string }
        Returns: boolean
      }
      fc_is_placement_staff: { Args: { p_tenant_id: string }; Returns: boolean }
      fc_is_relationship_participant: {
        Args: { p_relationship_id: string }
        Returns: boolean
      }
      fc_is_tenant_member: {
        Args: { p_tenant_id: string; p_user_id?: string }
        Returns: boolean
      }
      fc_mentorship_request_user: {
        Args: { p_request_id: string }
        Returns: boolean
      }
      fc_support_can_read_messages: {
        Args: { p_tenant_id: string }
        Returns: boolean
      }
      fc_support_sensitivity_permits: {
        Args: { p_granted: string; p_required: string }
        Returns: boolean
      }
      fc_tenant_module_enabled: {
        Args: { p_module_key: string; p_tenant_id: string }
        Returns: boolean
      }
      fc_tenant_visible: { Args: { p_tenant_id: string }; Returns: boolean }
      get_active_smtp_settings: {
        Args: { p_tenant_id?: string }
        Returns: {
          daily_limit: number
          from_email: string
          from_name: string
          id: string
          is_active: boolean
          provider_name: string
          rate_limit_per_second: number
          reply_to_email: string
          smtp_host: string
          smtp_port: number
          smtp_username: string
        }[]
      }
      get_actor_role: { Args: { p_user_id?: string }; Returns: string }
      get_admin_unread_count: { Args: never; Returns: number }
      get_app_context: { Args: never; Returns: Json }
      get_current_user_flags: {
        Args: never
        Returns: {
          id: string
          is_fully_approved: boolean
          lifecycle_status: string
          role: string
        }[]
      }
      get_expired_jobs_admin: {
        Args: { p_limit?: number; p_offset?: number; p_search?: string }
        Returns: {
          application_deadline: string
          company_id: string
          company_logo_url: string
          company_name: string
          created_at: string
          created_by: string
          deadline: string
          department: string
          description: string
          experience_level: string
          expires_at: string
          id: string
          is_active: boolean
          is_approved: boolean
          job_type: string
          location: string
          posted_by: string
          status: string
          title: string
        }[]
      }
      get_job_details: {
        Args: { p_id: string }
        Returns: {
          application_deadline: string
          application_url: string
          apply_url: string
          company_id: string
          company_logo_url: string
          company_name: string
          created_by: string
          deadline: string
          department: string
          description: string
          experience_level: string
          expires_at: string
          external_url: string
          id: string
          industry: string
          is_active: boolean
          is_approved: boolean
          is_rejected: boolean
          job_type: string
          location: string
          logo_url: string
          placement_drive_id: string
          placement_drive_title: string
          posted_by: string
          requirements: string
          salary_display_inr: string
          salary_max: number
          salary_min: number
          salary_range: string
          skills: string[]
          source_type: string
          status: string
          title: string
          user_id: string
        }[]
      }
      get_jobs_public_v5: {
        Args: {
          p_department?: string
          p_experience_level?: string
          p_industry?: string
          p_job_type?: string
          p_limit?: number
          p_location?: string
          p_offset?: number
          p_posted_since_days?: number
          p_salary_max?: number
          p_salary_min?: number
          p_search_query?: string
          p_sort_by?: string
          p_sort_order?: string
        }
        Returns: {
          application_deadline: string
          application_url: string
          apply_url: string
          company_id: string
          company_logo_url: string
          company_name: string
          created_at: string
          deadline: string
          department: string
          description: string
          experience_level: string
          external_url: string
          id: string
          industry: string
          is_active: boolean
          is_approved: boolean
          job_type: string
          location: string
          logo_url: string
          placement_drive_id: string
          placement_drive_title: string
          salary_max: number
          salary_min: number
          skills: string[]
          source_type: string
          status: string
          title: string
          total_count: number
        }[]
      }
      get_my_expired_jobs: {
        Args: { p_limit?: number; p_offset?: number; p_search?: string }
        Returns: {
          company_name: string
          created_at: string
          deadline: string
          id: string
          is_active: boolean
          is_approved: boolean
          job_type: string
          location: string
          title: string
          total_count: number
        }[]
      }
      get_my_permissions:
        | {
            Args: never
            Returns: {
              permission_name: string
            }[]
          }
        | { Args: { p_tenant_id?: string }; Returns: Json }
      get_my_profile_full: {
        Args: never
        Returns: {
          about: string | null
          avatar_url: string | null
          bio: string | null
          company_name: string | null
          company_size: string | null
          company_website: string | null
          created_at: string
          current_job_title: string | null
          current_position: string | null
          default_tenant_id: string | null
          degree_code: string | null
          degree_program: string | null
          department_id: string | null
          email: string
          expected_graduation_year: number | null
          first_name: string | null
          full_name: string | null
          graduation_year: number | null
          headline: string | null
          id: string
          industry: string | null
          is_active: boolean | null
          is_available_for_mentorship: boolean
          is_deleted: boolean
          is_private: boolean
          is_profile_complete: boolean | null
          last_name: string | null
          lifecycle_status: string
          linkedin_url: string | null
          location: string | null
          mentorship_topics: string[] | null
          onboarding_completed: boolean
          onboarding_completed_at: string | null
          onboarding_skipped: boolean
          phone: string | null
          phone_number: string | null
          profile_visibility: string
          resume_url: string | null
          searchable_in_directory: boolean
          show_contact_info: boolean
          show_email: boolean
          show_in_directory: boolean
          show_phone: boolean
          tenant_id: string
          twitter_url: string | null
          updated_at: string
          wants_job_alerts: boolean
          website_url: string | null
          whatsapp_connected_at: string | null
          whatsapp_phone: string | null
        }[]
        SetofOptions: {
          from: "*"
          to: "profiles"
          isOneToOne: false
          isSetofReturn: true
        }
      }
      get_news_admin_stats: {
        Args: { p_tenant_id?: string }
        Returns: {
          count: number
          status: string
        }[]
      }
      get_news_category_stats: {
        Args: { p_tenant_id?: string }
        Returns: {
          article_count: number
          category_name: string
          total_views: number
        }[]
      }
      get_news_views_over_time: {
        Args: { p_days?: number; p_tenant_id?: string }
        Returns: {
          view_count: number
          view_date: string
        }[]
      }
      get_notifications_paginated: {
        Args: { p_is_read?: boolean; p_limit?: number; p_offset?: number }
        Returns: {
          created_at: string | null
          id: string | null
          is_read: boolean | null
          link: string | null
          message: string | null
          metadata: Json | null
          read_at: string | null
          recipient_id: string | null
          title: string | null
          type: string | null
        }[]
        SetofOptions: {
          from: "*"
          to: "bell_notifications"
          isOneToOne: false
          isSetofReturn: true
        }
      }
      get_referrals_for_job: {
        Args: { p_job_id: string }
        Returns: {
          applicant: Json
          applicant_id: string
          converted_to_application_at: string
          converted_to_offer_at: string
          created_at: string
          id: string
          job_id: string
          outcome_status: string
          shared_by_profile_id: string
          sharer: Json
        }[]
      }
      get_role_priority: { Args: { p_role_name: string }; Returns: number }
      get_table_columns: {
        Args: { table_name: string }
        Returns: {
          column_default: string
          column_name: string
          data_type: string
          is_nullable: boolean
        }[]
      }
      get_unread_notification_count: { Args: never; Returns: number }
      get_user_role: { Args: { p_user_id?: string }; Returns: string }
      has_any_tenant_permission_for_user: {
        Args: { p_permission_name: string; p_user_id: string }
        Returns: boolean
      }
      has_platform_permission: {
        Args: { p_permission_name: string }
        Returns: boolean
      }
      has_platform_permission_for_user: {
        Args: { p_permission_name: string; p_user_id: string }
        Returns: boolean
      }
      has_tenant_permission: {
        Args: { p_permission_name: string; p_tenant_id: string }
        Returns: boolean
      }
      has_tenant_permission_for_user: {
        Args: {
          p_permission_name: string
          p_tenant_id: string
          p_user_id: string
        }
        Returns: boolean
      }
      increment_group_rate_limit: {
        Args: {
          p_action_type: string
          p_max_per_window: number
          p_window_interval?: string
        }
        Returns: undefined
      }
      increment_resource_download_count: {
        Args: { p_resource_id: string }
        Returns: number
      }
      invite_member_by_email: {
        Args: { p_email: string; p_group_id: string }
        Returns: string
      }
      is_admin_like: { Args: { p_user_id: string }; Returns: boolean }
      is_employer: { Args: { p_user_id?: string }; Returns: boolean }
      is_employer_user: { Args: { p_user_id: string }; Returns: boolean }
      is_group_admin: {
        Args: { p_group_id: string; p_user_id?: string }
        Returns: boolean
      }
      is_group_moderator: {
        Args: { p_group_id: string; p_user_id?: string }
        Returns: boolean
      }
      is_platform_admin: { Args: { p_user_id?: string }; Returns: boolean }
      is_service_role: { Args: never; Returns: boolean }
      is_super_admin: { Args: { p_user_id?: string }; Returns: boolean }
      is_tenant_admin: { Args: never; Returns: boolean }
      job_apply: {
        Args: {
          p_cover_letter?: string
          p_job_id: string
          p_resume_path?: string
        }
        Returns: {
          applied_at: string
          cover_letter: string | null
          created_at: string
          current_stage_id: string | null
          id: string
          job_id: string
          resume_url: string | null
          source: string | null
          status: string
          tenant_id: string
          updated_at: string
          user_id: string
        }
        SetofOptions: {
          from: "*"
          to: "job_applications"
          isOneToOne: true
          isSetofReturn: false
        }
      }
      join_group: { Args: { p_group_id: string }; Returns: string }
      leave_group: { Args: { p_group_id: string }; Returns: undefined }
      list_groups_for_current_user: {
        Args: never
        Returns: {
          alumni_only: boolean
          approval_status: string
          created_at: string
          created_by: string
          description: string
          group_avatar_url: string
          id: string
          is_admin: boolean
          is_admin_only_posts: boolean
          is_approved: boolean
          is_archived: boolean
          is_member: boolean
          is_private: boolean
          is_rejected: boolean
          name: string
          tags: string[]
          updated_at: string
        }[]
      }
      list_groups_for_current_user_paged: {
        Args: { p_limit?: number; p_offset?: number }
        Returns: {
          alumni_only: boolean
          approval_status: string
          created_at: string
          created_by: string
          description: string
          group_avatar_url: string
          id: string
          is_admin: boolean
          is_admin_only_posts: boolean
          is_approved: boolean
          is_archived: boolean
          is_member: boolean
          is_private: boolean
          is_rejected: boolean
          name: string
          tags: string[]
          updated_at: string
        }[]
      }
      list_pending_members: {
        Args: { p_group_id: string }
        Returns: {
          avatar_url: string
          full_name: string
          requested_at: string
          user_id: string
        }[]
      }
      log_group_action: {
        Args: { p_action: string; p_details?: Json; p_group_id: string }
        Returns: undefined
      }
      log_group_audit_event: {
        Args: {
          p_action: string
          p_actor_id: string
          p_details?: Json
          p_group_id: string
        }
        Returns: undefined
      }
      log_notification_delivery: {
        Args: {
          p_channel: string
          p_error_message?: string
          p_idempotency_key?: string
          p_notification_id: string
          p_notification_type: string
          p_recipient_id: string
          p_status: string
        }
        Returns: undefined
      }
      lookup_profiles_by_email: {
        Args: { p_emails: string[] }
        Returns: {
          full_name: string
          id: string
          role: string
        }[]
      }
      mark_all_notifications_read: { Args: never; Returns: undefined }
      mark_notification_read: {
        Args: { p_notification_id: string }
        Returns: undefined
      }
      mark_notification_unread: {
        Args: { p_notification_id: string }
        Returns: undefined
      }
      notify_user: {
        Args: {
          p_link?: string
          p_message: string
          p_metadata?: Json
          p_recipient_id: string
          p_title: string
          p_type: string
        }
        Returns: string
      }
      process_email_action: {
        Args: { p_admin_id?: string; p_token: string }
        Returns: Json
      }
      publish_scheduled_news: {
        Args: { p_tenant_id?: string }
        Returns: number
      }
      recommend_mentors_for_user: {
        Args: { p_limit?: number; p_offset?: number; p_user_id?: string }
        Returns: Json
      }
      reject_group: {
        Args: { p_group_id: string; p_reason?: string }
        Returns: undefined
      }
      reject_group_invite: {
        Args: { p_group_id?: string; p_invite_id?: string }
        Returns: string
      }
      reject_group_member: {
        Args: { p_group_id: string; p_user_id: string }
        Returns: undefined
      }
      remove_member: {
        Args: { p_group_id: string; p_user_id: string }
        Returns: undefined
      }
      require_feature_flag: { Args: { p_key: string }; Returns: undefined }
      resolve_news_tenant: { Args: { p_tenant_id: string }; Returns: string }
      review_campaign: {
        Args: { p_campaign_id: string; p_decision: string; p_notes?: string }
        Returns: {
          allow_anonymous: boolean | null
          compliance_disclaimer: string | null
          created_at: string | null
          created_by: string
          currency: string
          description: string | null
          ends_at: string | null
          goal_amount: number | null
          group_id: string
          id: string
          review_notes: string | null
          reviewed_at: string | null
          reviewed_by: string | null
          starts_at: string | null
          status: Database["public"]["Enums"]["campaign_status"] | null
          tenant_id: string
          title: string
          updated_at: string | null
        }
        SetofOptions: {
          from: "*"
          to: "group_campaigns"
          isOneToOne: true
          isSetofReturn: false
        }
      }
      send_event_reminders: { Args: never; Returns: undefined }
      set_group_admin_only_posts: {
        Args: { p_group_id: string; p_on: boolean }
        Returns: undefined
      }
      set_group_alumni_only: {
        Args: { p_group_id: string; p_on: boolean }
        Returns: undefined
      }
      set_member_role: {
        Args: { p_group_id: string; p_role: string; p_user_id: string }
        Returns: undefined
      }
      set_own_role: { Args: { p_new_role: string }; Returns: undefined }
      should_send_via_channel_v2: {
        Args: {
          p_channel: string
          p_notification_type: string
          p_recipient_id: string
          p_severity?: string
        }
        Returns: boolean
      }
      submit_campaign_contribution: {
        Args: {
          p_amount: number
          p_campaign_id: string
          p_donor_note?: string
          p_is_anonymous?: boolean
          p_proof_reference?: string
          p_proof_upload_url?: string
        }
        Returns: {
          amount: number
          campaign_id: string
          contributor_id: string
          created_at: string | null
          currency: string
          donor_note: string | null
          id: string
          is_anonymous: boolean | null
          proof_reference: string | null
          proof_upload_url: string | null
          status: Database["public"]["Enums"]["contribution_status"] | null
          submitted_at: string | null
          tenant_id: string
          updated_at: string | null
          verification_notes: string | null
          verified_at: string | null
          verified_by: string | null
        }
        SetofOptions: {
          from: "*"
          to: "campaign_contributions"
          isOneToOne: true
          isSetofReturn: false
        }
      }
      toggle_maintenance_mode: {
        Args: { p_enabled: boolean; p_message?: string }
        Returns: undefined
      }
      update_group_avatar: {
        Args: { p_group_id: string; p_url: string }
        Returns: undefined
      }
      update_group_rate_limit_settings: {
        Args: { p_group_id: string; p_settings?: Json }
        Returns: undefined
      }
      upsert_smtp_settings: {
        Args: {
          p_api_key: string
          p_daily_limit: number
          p_from_email: string
          p_from_name: string
          p_is_active: boolean
          p_provider_name: string
          p_rate_limit_per_second: number
          p_reply_to_email: string
          p_smtp_host: string
          p_smtp_password: string
          p_smtp_port: number
          p_smtp_username: string
          p_tenant_id: string
          p_use_tls: boolean
          p_webhook_secret: string
        }
        Returns: string
      }
      verify_campaign_contribution: {
        Args: {
          p_contribution_id: string
          p_decision: string
          p_notes?: string
        }
        Returns: {
          amount: number
          campaign_id: string
          contributor_id: string
          created_at: string | null
          currency: string
          donor_note: string | null
          id: string
          is_anonymous: boolean | null
          proof_reference: string | null
          proof_upload_url: string | null
          status: Database["public"]["Enums"]["contribution_status"] | null
          submitted_at: string | null
          tenant_id: string
          updated_at: string | null
          verification_notes: string | null
          verified_at: string | null
          verified_by: string | null
        }
        SetofOptions: {
          from: "*"
          to: "campaign_contributions"
          isOneToOne: true
          isSetofReturn: false
        }
      }
    }
    Enums: {
      alumni_giving_contribution_status:
        | "not_required"
        | "pending"
        | "payment_submitted"
        | "admin_verified"
        | "confirmed"
        | "failed"
        | "cancelled"
        | "refunded"
      alumni_giving_item_link_type:
        | "event"
        | "group"
        | "chapter"
        | "batch"
        | "department"
        | "institution"
      alumni_giving_item_purpose_type:
        | "event_fee"
        | "group_campaign"
        | "chapter_fund"
        | "batch_gift"
        | "department_project"
        | "institution_general"
      alumni_giving_item_status:
        | "draft"
        | "admin_review"
        | "active"
        | "paused"
        | "completed"
        | "rejected"
        | "cancelled"
      alumni_giving_payment_mode: "none" | "manual" | "mock"
      app_role_enum:
        | "alumni"
        | "employer"
        | "admin"
        | "super_admin"
        | "student"
        | "mentor"
      application_status_enum:
        | "new"
        | "screening"
        | "interview"
        | "offered"
        | "hired"
        | "rejected"
        | "withdrawn"
      audit_scope_type_enum:
        | "platform"
        | "tenant"
        | "support_session"
        | "system"
      campaign_status:
        | "draft"
        | "admin_review"
        | "active"
        | "paused"
        | "completed"
        | "rejected"
        | "cancelled"
      contribution_status:
        | "pending"
        | "payment_submitted"
        | "admin_verified"
        | "confirmed"
        | "failed"
        | "cancelled"
        | "refunded"
      digest_frequency_enum: "immediate" | "hourly" | "daily" | "weekly"
      import_status_enum:
        | "pending"
        | "validating"
        | "processing"
        | "completed"
        | "failed"
        | "cancelled"
        | "dry_run"
        | "preview"
        | "rolled_back"
        | "inserted"
        | "updated"
        | "skipped"
        | "duplicate"
        | "error"
      job_status_enum: "draft" | "published" | "closed" | "archived"
      mentorship_request_status_enum:
        | "pending"
        | "accepted"
        | "rejected"
        | "cancelled"
      mentorship_status_enum:
        | "pending"
        | "active"
        | "paused"
        | "completed"
        | "cancelled"
      notification_channel_enum: "in_app" | "email" | "sms" | "push"
      notification_event_severity_enum:
        | "info"
        | "warning"
        | "error"
        | "critical"
      notification_status_enum:
        | "pending"
        | "queued"
        | "sent"
        | "delivered"
        | "read"
        | "failed"
        | "cancelled"
      offer_status_enum: "draft" | "sent" | "accepted" | "declined" | "expired"
      placement_drive_status_enum: "draft" | "active" | "closed" | "archived"
      platform_role_enum:
        | "platform_owner"
        | "platform_admin"
        | "implementation_officer"
      profile_approval_status: "pending" | "approved" | "rejected"
      support_session_status_enum:
        | "requested"
        | "approved"
        | "denied"
        | "active"
        | "expired"
        | "revoked"
      support_ticket_priority_enum: "low" | "medium" | "high" | "critical"
      support_ticket_status_enum: "open" | "pending" | "resolved" | "closed"
      tenant_role_enum:
        | "institute_owner"
        | "tenant_admin"
        | "admin"
        | "moderator"
        | "staff"
        | "placement_officer"
        | "faculty"
        | "student"
        | "alumni"
        | "employer"
        | "recruiter"
        | "mentor"
        | "viewer"
      tenant_status_enum:
        | "discovery"
        | "implementation"
        | "active"
        | "suspended"
        | "retirement_pending"
        | "retired"
    }
    CompositeTypes: {
      [_ in never]: never
    }
  }
}

type DatabaseWithoutInternals = Omit<Database, "__InternalSupabase">

type DefaultSchema = DatabaseWithoutInternals[Extract<keyof Database, "public">]

export type Tables<
  DefaultSchemaTableNameOrOptions extends
    | keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
        DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])
    : never = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
      DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])[TableName] extends {
      Row: infer R
    }
    ? R
    : never
  : DefaultSchemaTableNameOrOptions extends keyof (DefaultSchema["Tables"] &
        DefaultSchema["Views"])
    ? (DefaultSchema["Tables"] &
        DefaultSchema["Views"])[DefaultSchemaTableNameOrOptions] extends {
        Row: infer R
      }
      ? R
      : never
    : never

export type TablesInsert<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Insert: infer I
    }
    ? I
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Insert: infer I
      }
      ? I
      : never
    : never

export type TablesUpdate<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Update: infer U
    }
    ? U
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Update: infer U
      }
      ? U
      : never
    : never

export type Enums<
  DefaultSchemaEnumNameOrOptions extends
    | keyof DefaultSchema["Enums"]
    | { schema: keyof DatabaseWithoutInternals },
  EnumName extends DefaultSchemaEnumNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"]
    : never = never,
> = DefaultSchemaEnumNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"][EnumName]
  : DefaultSchemaEnumNameOrOptions extends keyof DefaultSchema["Enums"]
    ? DefaultSchema["Enums"][DefaultSchemaEnumNameOrOptions]
    : never

export type CompositeTypes<
  PublicCompositeTypeNameOrOptions extends
    | keyof DefaultSchema["CompositeTypes"]
    | { schema: keyof DatabaseWithoutInternals },
  CompositeTypeName extends PublicCompositeTypeNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"]
    : never = never,
> = PublicCompositeTypeNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"][CompositeTypeName]
  : PublicCompositeTypeNameOrOptions extends keyof DefaultSchema["CompositeTypes"]
    ? DefaultSchema["CompositeTypes"][PublicCompositeTypeNameOrOptions]
    : never

export const Constants = {
  public: {
    Enums: {
      alumni_giving_contribution_status: [
        "not_required",
        "pending",
        "payment_submitted",
        "admin_verified",
        "confirmed",
        "failed",
        "cancelled",
        "refunded",
      ],
      alumni_giving_item_link_type: [
        "event",
        "group",
        "chapter",
        "batch",
        "department",
        "institution",
      ],
      alumni_giving_item_purpose_type: [
        "event_fee",
        "group_campaign",
        "chapter_fund",
        "batch_gift",
        "department_project",
        "institution_general",
      ],
      alumni_giving_item_status: [
        "draft",
        "admin_review",
        "active",
        "paused",
        "completed",
        "rejected",
        "cancelled",
      ],
      alumni_giving_payment_mode: ["none", "manual", "mock"],
      app_role_enum: [
        "alumni",
        "employer",
        "admin",
        "super_admin",
        "student",
        "mentor",
      ],
      application_status_enum: [
        "new",
        "screening",
        "interview",
        "offered",
        "hired",
        "rejected",
        "withdrawn",
      ],
      audit_scope_type_enum: [
        "platform",
        "tenant",
        "support_session",
        "system",
      ],
      campaign_status: [
        "draft",
        "admin_review",
        "active",
        "paused",
        "completed",
        "rejected",
        "cancelled",
      ],
      contribution_status: [
        "pending",
        "payment_submitted",
        "admin_verified",
        "confirmed",
        "failed",
        "cancelled",
        "refunded",
      ],
      digest_frequency_enum: ["immediate", "hourly", "daily", "weekly"],
      import_status_enum: [
        "pending",
        "validating",
        "processing",
        "completed",
        "failed",
        "cancelled",
        "dry_run",
        "preview",
        "rolled_back",
        "inserted",
        "updated",
        "skipped",
        "duplicate",
        "error",
      ],
      job_status_enum: ["draft", "published", "closed", "archived"],
      mentorship_request_status_enum: [
        "pending",
        "accepted",
        "rejected",
        "cancelled",
      ],
      mentorship_status_enum: [
        "pending",
        "active",
        "paused",
        "completed",
        "cancelled",
      ],
      notification_channel_enum: ["in_app", "email", "sms", "push"],
      notification_event_severity_enum: [
        "info",
        "warning",
        "error",
        "critical",
      ],
      notification_status_enum: [
        "pending",
        "queued",
        "sent",
        "delivered",
        "read",
        "failed",
        "cancelled",
      ],
      offer_status_enum: ["draft", "sent", "accepted", "declined", "expired"],
      placement_drive_status_enum: ["draft", "active", "closed", "archived"],
      platform_role_enum: [
        "platform_owner",
        "platform_admin",
        "implementation_officer",
      ],
      profile_approval_status: ["pending", "approved", "rejected"],
      support_session_status_enum: [
        "requested",
        "approved",
        "denied",
        "active",
        "expired",
        "revoked",
      ],
      support_ticket_priority_enum: ["low", "medium", "high", "critical"],
      support_ticket_status_enum: ["open", "pending", "resolved", "closed"],
      tenant_role_enum: [
        "institute_owner",
        "tenant_admin",
        "admin",
        "moderator",
        "staff",
        "placement_officer",
        "faculty",
        "student",
        "alumni",
        "employer",
        "recruiter",
        "mentor",
        "viewer",
      ],
      tenant_status_enum: [
        "discovery",
        "implementation",
        "active",
        "suspended",
        "retirement_pending",
        "retired",
      ],
    },
  },
} as const

