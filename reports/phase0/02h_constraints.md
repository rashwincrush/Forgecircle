# Phase 0.2h — Constraints

*Generated: 2026-07-26T11:58:27.256042Z*

| Table | Constraint | Type | Local Column | Reference |
| --- | --- | --- | --- | --- |
| forge.admin_actions | 49505_50068_10_not_null | CHECK |  |  |
| forge.admin_actions | 49505_50068_1_not_null | CHECK |  |  |
| forge.admin_actions | 49505_50068_2_not_null | CHECK |  |  |
| forge.admin_actions | 49505_50068_3_not_null | CHECK |  |  |
| forge.admin_actions | 49505_50068_4_not_null | CHECK |  |  |
| forge.admin_actions | 49505_50068_9_not_null | CHECK |  |  |
| forge.admin_actions | admin_actions_actor_id_fkey | FOREIGN KEY | actor_id | forge.profiles.id |
| forge.admin_actions | admin_actions_pkey | PRIMARY KEY | id | forge.admin_actions.id |
| forge.admin_actions | admin_actions_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.alumni_profiles | 49505_50414_10_not_null | CHECK |  |  |
| forge.alumni_profiles | 49505_50414_11_not_null | CHECK |  |  |
| forge.alumni_profiles | 49505_50414_1_not_null | CHECK |  |  |
| forge.alumni_profiles | 49505_50414_2_not_null | CHECK |  |  |
| forge.alumni_profiles | 49505_50414_3_not_null | CHECK |  |  |
| forge.alumni_profiles | 49505_50414_9_not_null | CHECK |  |  |
| forge.alumni_profiles | alumni_profiles_pkey | PRIMARY KEY | id | forge.alumni_profiles.id |
| forge.alumni_profiles | alumni_profiles_profile_id_fkey | FOREIGN KEY | profile_id | forge.profiles.id |
| forge.alumni_profiles | alumni_profiles_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.alumni_profiles | alumni_profiles_tenant_id_profile_id_key | UNIQUE | profile_id | forge.alumni_profiles.profile_id |
| forge.alumni_profiles | alumni_profiles_tenant_id_profile_id_key | UNIQUE | profile_id | forge.alumni_profiles.tenant_id |
| forge.alumni_profiles | alumni_profiles_tenant_id_profile_id_key | UNIQUE | tenant_id | forge.alumni_profiles.profile_id |
| forge.alumni_profiles | alumni_profiles_tenant_id_profile_id_key | UNIQUE | tenant_id | forge.alumni_profiles.tenant_id |
| forge.api_versions | 49505_52422_1_not_null | CHECK |  |  |
| forge.api_versions | 49505_52422_2_not_null | CHECK |  |  |
| forge.api_versions | 49505_52422_3_not_null | CHECK |  |  |
| forge.api_versions | 49505_52422_5_not_null | CHECK |  |  |
| forge.api_versions | 49505_52422_7_not_null | CHECK |  |  |
| forge.api_versions | 49505_52422_8_not_null | CHECK |  |  |
| forge.api_versions | api_versions_pkey | PRIMARY KEY | id | forge.api_versions.id |
| forge.api_versions | api_versions_version_key | UNIQUE | version | forge.api_versions.version |
| forge.audit_events | 49505_49880_12_not_null | CHECK |  |  |
| forge.audit_events | 49505_49880_16_not_null | CHECK |  |  |
| forge.audit_events | 49505_49880_1_not_null | CHECK |  |  |
| forge.audit_events | 49505_49880_2_not_null | CHECK |  |  |
| forge.audit_events | 49505_49880_7_not_null | CHECK |  |  |
| forge.audit_events | audit_events_actor_id_fkey | FOREIGN KEY | actor_id | forge.profiles.id |
| forge.audit_events | audit_events_pkey | PRIMARY KEY | id | forge.audit_events.id |
| forge.audit_events | audit_events_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.audit_events | audit_tenant_scope_requires_tenant | CHECK |  | forge.audit_events.tenant_id |
| forge.audit_events | audit_tenant_scope_requires_tenant | CHECK |  | forge.audit_events.scope_type |
| forge.companies | 49505_50792_10_not_null | CHECK |  |  |
| forge.companies | 49505_50792_11_not_null | CHECK |  |  |
| forge.companies | 49505_50792_1_not_null | CHECK |  |  |
| forge.companies | 49505_50792_2_not_null | CHECK |  |  |
| forge.companies | 49505_50792_3_not_null | CHECK |  |  |
| forge.companies | 49505_50792_7_not_null | CHECK |  |  |
| forge.companies | 49505_50792_8_not_null | CHECK |  |  |
| forge.companies | companies_created_by_fkey | FOREIGN KEY | created_by | forge.profiles.id |
| forge.companies | companies_pkey | PRIMARY KEY | id | forge.companies.id |
| forge.companies | companies_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.company_team_members | 49505_50912_1_not_null | CHECK |  |  |
| forge.company_team_members | 49505_50912_2_not_null | CHECK |  |  |
| forge.company_team_members | 49505_50912_3_not_null | CHECK |  |  |
| forge.company_team_members | 49505_50912_4_not_null | CHECK |  |  |
| forge.company_team_members | 49505_50912_5_not_null | CHECK |  |  |
| forge.company_team_members | 49505_50912_6_not_null | CHECK |  |  |
| forge.company_team_members | 49505_50912_8_not_null | CHECK |  |  |
| forge.company_team_members | 49505_50912_9_not_null | CHECK |  |  |
| forge.company_team_members | company_team_members_company_id_fkey | FOREIGN KEY | company_id | forge.companies.id |
| forge.company_team_members | company_team_members_company_id_user_id_key | UNIQUE | company_id | forge.company_team_members.company_id |
| forge.company_team_members | company_team_members_company_id_user_id_key | UNIQUE | company_id | forge.company_team_members.user_id |
| forge.company_team_members | company_team_members_company_id_user_id_key | UNIQUE | user_id | forge.company_team_members.user_id |
| forge.company_team_members | company_team_members_company_id_user_id_key | UNIQUE | user_id | forge.company_team_members.company_id |
| forge.company_team_members | company_team_members_pkey | PRIMARY KEY | id | forge.company_team_members.id |
| forge.company_team_members | company_team_members_tenant_membership_id_fkey | FOREIGN KEY | tenant_membership_id | forge.tenant_memberships.id |
| forge.company_team_members | company_team_members_user_id_fkey | FOREIGN KEY | user_id | forge.profiles.id |
| forge.consent_versions | 49505_52396_10_not_null | CHECK |  |  |
| forge.consent_versions | 49505_52396_1_not_null | CHECK |  |  |
| forge.consent_versions | 49505_52396_2_not_null | CHECK |  |  |
| forge.consent_versions | 49505_52396_3_not_null | CHECK |  |  |
| forge.consent_versions | 49505_52396_4_not_null | CHECK |  |  |
| forge.consent_versions | 49505_52396_5_not_null | CHECK |  |  |
| forge.consent_versions | 49505_52396_6_not_null | CHECK |  |  |
| forge.consent_versions | 49505_52396_7_not_null | CHECK |  |  |
| forge.consent_versions | 49505_52396_9_not_null | CHECK |  |  |
| forge.consent_versions | consent_versions_consent_key_version_key | UNIQUE | consent_key | forge.consent_versions.consent_key |
| forge.consent_versions | consent_versions_consent_key_version_key | UNIQUE | version | forge.consent_versions.version |
| forge.consent_versions | consent_versions_consent_key_version_key | UNIQUE | consent_key | forge.consent_versions.version |
| forge.consent_versions | consent_versions_consent_key_version_key | UNIQUE | version | forge.consent_versions.consent_key |
| forge.consent_versions | consent_versions_pkey | PRIMARY KEY | id | forge.consent_versions.id |
| forge.content_moderation | 49505_50090_11_not_null | CHECK |  |  |
| forge.content_moderation | 49505_50090_12_not_null | CHECK |  |  |
| forge.content_moderation | 49505_50090_1_not_null | CHECK |  |  |
| forge.content_moderation | 49505_50090_2_not_null | CHECK |  |  |
| forge.content_moderation | 49505_50090_3_not_null | CHECK |  |  |
| forge.content_moderation | 49505_50090_4_not_null | CHECK |  |  |
| forge.content_moderation | 49505_50090_7_not_null | CHECK |  |  |
| forge.content_moderation | content_moderation_pkey | PRIMARY KEY | id | forge.content_moderation.id |
| forge.content_moderation | content_moderation_reported_by_fkey | FOREIGN KEY | reported_by | forge.profiles.id |
| forge.content_moderation | content_moderation_reviewed_by_fkey | FOREIGN KEY | reviewed_by | forge.profiles.id |
| forge.content_moderation | content_moderation_status_check | CHECK |  | forge.content_moderation.status |
| forge.content_moderation | content_moderation_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.conversation_members | 49505_51679_1_not_null | CHECK |  |  |
| forge.conversation_members | 49505_51679_2_not_null | CHECK |  |  |
| forge.conversation_members | 49505_51679_3_not_null | CHECK |  |  |
| forge.conversation_members | 49505_51679_4_not_null | CHECK |  |  |
| forge.conversation_members | 49505_51679_5_not_null | CHECK |  |  |
| forge.conversation_members | 49505_51679_6_not_null | CHECK |  |  |
| forge.conversation_members | 49505_51679_7_not_null | CHECK |  |  |
| forge.conversation_members | conversation_members_conversation_id_fkey | FOREIGN KEY | conversation_id | forge.conversations.id |
| forge.conversation_members | conversation_members_conversation_id_user_id_key | UNIQUE | user_id | forge.conversation_members.conversation_id |
| forge.conversation_members | conversation_members_conversation_id_user_id_key | UNIQUE | conversation_id | forge.conversation_members.conversation_id |
| forge.conversation_members | conversation_members_conversation_id_user_id_key | UNIQUE | conversation_id | forge.conversation_members.user_id |
| forge.conversation_members | conversation_members_conversation_id_user_id_key | UNIQUE | user_id | forge.conversation_members.user_id |
| forge.conversation_members | conversation_members_pkey | PRIMARY KEY | id | forge.conversation_members.id |
| forge.conversation_members | conversation_members_user_id_fkey | FOREIGN KEY | user_id | forge.profiles.id |
| forge.conversation_participants | 49505_51705_1_not_null | CHECK |  |  |
| forge.conversation_participants | 49505_51705_2_not_null | CHECK |  |  |
| forge.conversation_participants | 49505_51705_3_not_null | CHECK |  |  |
| forge.conversation_participants | 49505_51705_5_not_null | CHECK |  |  |
| forge.conversation_participants | 49505_51705_6_not_null | CHECK |  |  |
| forge.conversation_participants | 49505_51705_7_not_null | CHECK |  |  |
| forge.conversation_participants | conversation_participants_conversation_id_fkey | FOREIGN KEY | conversation_id | forge.conversations.id |
| forge.conversation_participants | conversation_participants_conversation_id_user_id_key | UNIQUE | user_id | forge.conversation_participants.conversation_id |
| forge.conversation_participants | conversation_participants_conversation_id_user_id_key | UNIQUE | conversation_id | forge.conversation_participants.user_id |
| forge.conversation_participants | conversation_participants_conversation_id_user_id_key | UNIQUE | user_id | forge.conversation_participants.user_id |
| forge.conversation_participants | conversation_participants_conversation_id_user_id_key | UNIQUE | conversation_id | forge.conversation_participants.conversation_id |
| forge.conversation_participants | conversation_participants_pkey | PRIMARY KEY | id | forge.conversation_participants.id |
| forge.conversation_participants | conversation_participants_user_id_fkey | FOREIGN KEY | user_id | forge.profiles.id |
| forge.conversations | 49505_51635_1_not_null | CHECK |  |  |
| forge.conversations | 49505_51635_2_not_null | CHECK |  |  |
| forge.conversations | 49505_51635_3_not_null | CHECK |  |  |
| forge.conversations | 49505_51635_4_not_null | CHECK |  |  |
| forge.conversations | 49505_51635_6_not_null | CHECK |  |  |
| forge.conversations | 49505_51635_8_not_null | CHECK |  |  |
| forge.conversations | 49505_51635_9_not_null | CHECK |  |  |
| forge.conversations | conversations_created_by_fkey | FOREIGN KEY | created_by | forge.profiles.id |
| forge.conversations | conversations_pkey | PRIMARY KEY | id | forge.conversations.id |
| forge.conversations | conversations_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.csv_import_history | 49505_52176_10_not_null | CHECK |  |  |
| forge.csv_import_history | 49505_52176_1_not_null | CHECK |  |  |
| forge.csv_import_history | 49505_52176_2_not_null | CHECK |  |  |
| forge.csv_import_history | 49505_52176_3_not_null | CHECK |  |  |
| forge.csv_import_history | 49505_52176_7_not_null | CHECK |  |  |
| forge.csv_import_history | 49505_52176_9_not_null | CHECK |  |  |
| forge.csv_import_history | csv_import_history_import_batch_id_fkey | FOREIGN KEY | import_batch_id | forge.import_batches.id |
| forge.csv_import_history | csv_import_history_pkey | PRIMARY KEY | id | forge.csv_import_history.id |
| forge.csv_import_history | csv_import_history_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.csv_import_history | csv_import_history_user_id_fkey | FOREIGN KEY | user_id | forge.profiles.id |
| forge.degree_programs | 49505_52233_1_not_null | CHECK |  |  |
| forge.degree_programs | 49505_52233_2_not_null | CHECK |  |  |
| forge.degree_programs | 49505_52233_3_not_null | CHECK |  |  |
| forge.degree_programs | 49505_52233_4_not_null | CHECK |  |  |
| forge.degree_programs | 49505_52233_7_not_null | CHECK |  |  |
| forge.degree_programs | 49505_52233_8_not_null | CHECK |  |  |
| forge.degree_programs | 49505_52233_9_not_null | CHECK |  |  |
| forge.degree_programs | degree_programs_degree_id_code_key | UNIQUE | degree_id | forge.degree_programs.code |
| forge.degree_programs | degree_programs_degree_id_code_key | UNIQUE | code | forge.degree_programs.code |
| forge.degree_programs | degree_programs_degree_id_code_key | UNIQUE | code | forge.degree_programs.degree_id |
| forge.degree_programs | degree_programs_degree_id_code_key | UNIQUE | degree_id | forge.degree_programs.degree_id |
| forge.degree_programs | degree_programs_degree_id_fkey | FOREIGN KEY | degree_id | forge.degrees.id |
| forge.degree_programs | degree_programs_pkey | PRIMARY KEY | id | forge.degree_programs.id |
| forge.degrees | 49505_52220_1_not_null | CHECK |  |  |
| forge.degrees | 49505_52220_2_not_null | CHECK |  |  |
| forge.degrees | 49505_52220_3_not_null | CHECK |  |  |
| forge.degrees | 49505_52220_6_not_null | CHECK |  |  |
| forge.degrees | 49505_52220_7_not_null | CHECK |  |  |
| forge.degrees | 49505_52220_8_not_null | CHECK |  |  |
| forge.degrees | degrees_code_key | UNIQUE | code | forge.degrees.code |
| forge.degrees | degrees_pkey | PRIMARY KEY | id | forge.degrees.id |
| forge.departments | 49505_50006_1_not_null | CHECK |  |  |
| forge.departments | 49505_50006_2_not_null | CHECK |  |  |
| forge.departments | 49505_50006_3_not_null | CHECK |  |  |
| forge.departments | 49505_50006_6_not_null | CHECK |  |  |
| forge.departments | 49505_50006_7_not_null | CHECK |  |  |
| forge.departments | 49505_50006_8_not_null | CHECK |  |  |
| forge.departments | departments_parent_department_id_fkey | FOREIGN KEY | parent_department_id | forge.departments.id |
| forge.departments | departments_pkey | PRIMARY KEY | id | forge.departments.id |
| forge.departments | departments_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.departments | departments_tenant_id_name_key | UNIQUE | tenant_id | forge.departments.tenant_id |
| forge.departments | departments_tenant_id_name_key | UNIQUE | name | forge.departments.tenant_id |
| forge.departments | departments_tenant_id_name_key | UNIQUE | tenant_id | forge.departments.name |
| forge.departments | departments_tenant_id_name_key | UNIQUE | name | forge.departments.name |
| forge.dm_messages | 49505_51772_1_not_null | CHECK |  |  |
| forge.dm_messages | 49505_51772_2_not_null | CHECK |  |  |
| forge.dm_messages | 49505_51772_3_not_null | CHECK |  |  |
| forge.dm_messages | 49505_51772_4_not_null | CHECK |  |  |
| forge.dm_messages | 49505_51772_5_not_null | CHECK |  |  |
| forge.dm_messages | 49505_51772_6_not_null | CHECK |  |  |
| forge.dm_messages | dm_messages_dm_thread_id_fkey | FOREIGN KEY | dm_thread_id | forge.dm_threads.id |
| forge.dm_messages | dm_messages_pkey | PRIMARY KEY | id | forge.dm_messages.id |
| forge.dm_messages | dm_messages_sender_id_fkey | FOREIGN KEY | sender_id | forge.profiles.id |
| forge.dm_participants | 49505_51751_1_not_null | CHECK |  |  |
| forge.dm_participants | 49505_51751_2_not_null | CHECK |  |  |
| forge.dm_participants | 49505_51751_3_not_null | CHECK |  |  |
| forge.dm_participants | 49505_51751_4_not_null | CHECK |  |  |
| forge.dm_participants | dm_participants_dm_thread_id_fkey | FOREIGN KEY | dm_thread_id | forge.dm_threads.id |
| forge.dm_participants | dm_participants_dm_thread_id_user_id_key | UNIQUE | dm_thread_id | forge.dm_participants.dm_thread_id |
| forge.dm_participants | dm_participants_dm_thread_id_user_id_key | UNIQUE | user_id | forge.dm_participants.user_id |
| forge.dm_participants | dm_participants_dm_thread_id_user_id_key | UNIQUE | dm_thread_id | forge.dm_participants.user_id |
| forge.dm_participants | dm_participants_dm_thread_id_user_id_key | UNIQUE | user_id | forge.dm_participants.dm_thread_id |
| forge.dm_participants | dm_participants_pkey | PRIMARY KEY | id | forge.dm_participants.id |
| forge.dm_participants | dm_participants_user_id_fkey | FOREIGN KEY | user_id | forge.profiles.id |
| forge.dm_threads | 49505_51659_1_not_null | CHECK |  |  |
| forge.dm_threads | 49505_51659_2_not_null | CHECK |  |  |
| forge.dm_threads | 49505_51659_4_not_null | CHECK |  |  |
| forge.dm_threads | 49505_51659_5_not_null | CHECK |  |  |
| forge.dm_threads | dm_threads_created_by_fkey | FOREIGN KEY | created_by | forge.profiles.id |
| forge.dm_threads | dm_threads_pkey | PRIMARY KEY | id | forge.dm_threads.id |
| forge.dm_threads | dm_threads_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.education_history | 49505_50249_11_not_null | CHECK |  |  |
| forge.education_history | 49505_50249_12_not_null | CHECK |  |  |
| forge.education_history | 49505_50249_13_not_null | CHECK |  |  |
| forge.education_history | 49505_50249_1_not_null | CHECK |  |  |
| forge.education_history | 49505_50249_2_not_null | CHECK |  |  |
| forge.education_history | 49505_50249_3_not_null | CHECK |  |  |
| forge.education_history | 49505_50249_8_not_null | CHECK |  |  |
| forge.education_history | education_history_pkey | PRIMARY KEY | id | forge.education_history.id |
| forge.education_history | education_history_profile_id_fkey | FOREIGN KEY | profile_id | forge.profiles.id |
| forge.education_history | education_history_visibility_check | CHECK |  | forge.education_history.visibility |
| forge.email_template_versions | 49505_52377_10_not_null | CHECK |  |  |
| forge.email_template_versions | 49505_52377_11_not_null | CHECK |  |  |
| forge.email_template_versions | 49505_52377_1_not_null | CHECK |  |  |
| forge.email_template_versions | 49505_52377_2_not_null | CHECK |  |  |
| forge.email_template_versions | 49505_52377_3_not_null | CHECK |  |  |
| forge.email_template_versions | 49505_52377_4_not_null | CHECK |  |  |
| forge.email_template_versions | 49505_52377_7_not_null | CHECK |  |  |
| forge.email_template_versions | email_template_versions_email_template_id_fkey | FOREIGN KEY | email_template_id | forge.email_templates.id |
| forge.email_template_versions | email_template_versions_email_template_id_version_number_key | UNIQUE | email_template_id | forge.email_template_versions.version_number |
| forge.email_template_versions | email_template_versions_email_template_id_version_number_key | UNIQUE | version_number | forge.email_template_versions.version_number |
| forge.email_template_versions | email_template_versions_email_template_id_version_number_key | UNIQUE | email_template_id | forge.email_template_versions.email_template_id |
| forge.email_template_versions | email_template_versions_email_template_id_version_number_key | UNIQUE | version_number | forge.email_template_versions.email_template_id |
| forge.email_template_versions | email_template_versions_pkey | PRIMARY KEY | id | forge.email_template_versions.id |
| forge.email_templates | 49505_52362_10_not_null | CHECK |  |  |
| forge.email_templates | 49505_52362_11_not_null | CHECK |  |  |
| forge.email_templates | 49505_52362_1_not_null | CHECK |  |  |
| forge.email_templates | 49505_52362_2_not_null | CHECK |  |  |
| forge.email_templates | 49505_52362_3_not_null | CHECK |  |  |
| forge.email_templates | 49505_52362_5_not_null | CHECK |  |  |
| forge.email_templates | 49505_52362_8_not_null | CHECK |  |  |
| forge.email_templates | 49505_52362_9_not_null | CHECK |  |  |
| forge.email_templates | email_templates_pkey | PRIMARY KEY | id | forge.email_templates.id |
| forge.email_templates | email_templates_template_key_key | UNIQUE | template_key | forge.email_templates.template_key |
| forge.employer_pipeline_stages | 49505_50839_1_not_null | CHECK |  |  |
| forge.employer_pipeline_stages | 49505_50839_2_not_null | CHECK |  |  |
| forge.employer_pipeline_stages | 49505_50839_3_not_null | CHECK |  |  |
| forge.employer_pipeline_stages | 49505_50839_4_not_null | CHECK |  |  |
| forge.employer_pipeline_stages | 49505_50839_6_not_null | CHECK |  |  |
| forge.employer_pipeline_stages | 49505_50839_8_not_null | CHECK |  |  |
| forge.employer_pipeline_stages | 49505_50839_9_not_null | CHECK |  |  |
| forge.employer_pipeline_stages | employer_pipeline_stages_created_by_fkey | FOREIGN KEY | created_by | forge.profiles.id |
| forge.employer_pipeline_stages | employer_pipeline_stages_pkey | PRIMARY KEY | id | forge.employer_pipeline_stages.id |
| forge.employer_pipeline_stages | employer_pipeline_stages_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.employer_pipeline_stages | employer_pipeline_stages_tenant_id_name_key | UNIQUE | tenant_id | forge.employer_pipeline_stages.tenant_id |
| forge.employer_pipeline_stages | employer_pipeline_stages_tenant_id_name_key | UNIQUE | name | forge.employer_pipeline_stages.name |
| forge.employer_pipeline_stages | employer_pipeline_stages_tenant_id_name_key | UNIQUE | name | forge.employer_pipeline_stages.tenant_id |
| forge.employer_pipeline_stages | employer_pipeline_stages_tenant_id_name_key | UNIQUE | tenant_id | forge.employer_pipeline_stages.name |
| forge.feature_catalog | 49505_49745_1_not_null | CHECK |  |  |
| forge.feature_catalog | 49505_49745_2_not_null | CHECK |  |  |
| forge.feature_catalog | 49505_49745_3_not_null | CHECK |  |  |
| forge.feature_catalog | 49505_49745_5_not_null | CHECK |  |  |
| forge.feature_catalog | 49505_49745_6_not_null | CHECK |  |  |
| forge.feature_catalog | feature_catalog_feature_key_key | UNIQUE | feature_key | forge.feature_catalog.feature_key |
| forge.feature_catalog | feature_catalog_pkey | PRIMARY KEY | id | forge.feature_catalog.id |
| forge.feature_dependencies | 49505_52252_1_not_null | CHECK |  |  |
| forge.feature_dependencies | 49505_52252_2_not_null | CHECK |  |  |
| forge.feature_dependencies | 49505_52252_3_not_null | CHECK |  |  |
| forge.feature_dependencies | 49505_52252_4_not_null | CHECK |  |  |
| forge.feature_dependencies | 49505_52252_5_not_null | CHECK |  |  |
| forge.feature_dependencies | 49505_52252_6_not_null | CHECK |  |  |
| forge.feature_dependencies | feature_dependencies_child_feature_id_fkey | FOREIGN KEY | child_feature_id | forge.feature_catalog.id |
| forge.feature_dependencies | feature_dependencies_no_self_loop | CHECK |  | forge.feature_dependencies.parent_feature_id |
| forge.feature_dependencies | feature_dependencies_no_self_loop | CHECK |  | forge.feature_dependencies.child_feature_id |
| forge.feature_dependencies | feature_dependencies_parent_feature_id_fkey | FOREIGN KEY | parent_feature_id | forge.feature_catalog.id |
| forge.feature_dependencies | feature_dependencies_pkey | PRIMARY KEY | id | forge.feature_dependencies.id |
| forge.feature_permission_requirements | 49505_49757_1_not_null | CHECK |  |  |
| forge.feature_permission_requirements | 49505_49757_2_not_null | CHECK |  |  |
| forge.feature_permission_requirements | 49505_49757_3_not_null | CHECK |  |  |
| forge.feature_permission_requirements | 49505_49757_4_not_null | CHECK |  |  |
| forge.feature_permission_requirements | 49505_49757_5_not_null | CHECK |  |  |
| forge.feature_permission_requirements | feature_permission_requiremen_feature_id_permission_id_acti_key | UNIQUE | permission_id | forge.feature_permission_requirements.action |
| forge.feature_permission_requirements | feature_permission_requiremen_feature_id_permission_id_acti_key | UNIQUE | action | forge.feature_permission_requirements.feature_id |
| forge.feature_permission_requirements | feature_permission_requiremen_feature_id_permission_id_acti_key | UNIQUE | permission_id | forge.feature_permission_requirements.feature_id |
| forge.feature_permission_requirements | feature_permission_requiremen_feature_id_permission_id_acti_key | UNIQUE | feature_id | forge.feature_permission_requirements.feature_id |
| forge.feature_permission_requirements | feature_permission_requiremen_feature_id_permission_id_acti_key | UNIQUE | action | forge.feature_permission_requirements.permission_id |
| forge.feature_permission_requirements | feature_permission_requiremen_feature_id_permission_id_acti_key | UNIQUE | permission_id | forge.feature_permission_requirements.permission_id |
| forge.feature_permission_requirements | feature_permission_requiremen_feature_id_permission_id_acti_key | UNIQUE | feature_id | forge.feature_permission_requirements.permission_id |
| forge.feature_permission_requirements | feature_permission_requiremen_feature_id_permission_id_acti_key | UNIQUE | action | forge.feature_permission_requirements.action |
| forge.feature_permission_requirements | feature_permission_requiremen_feature_id_permission_id_acti_key | UNIQUE | feature_id | forge.feature_permission_requirements.action |
| forge.feature_permission_requirements | feature_permission_requirements_feature_id_fkey | FOREIGN KEY | feature_id | forge.feature_catalog.id |
| forge.feature_permission_requirements | feature_permission_requirements_permission_id_fkey | FOREIGN KEY | permission_id | forge.permission_catalog.id |
| forge.feature_permission_requirements | feature_permission_requirements_pkey | PRIMARY KEY | id | forge.feature_permission_requirements.id |
| forge.import_batch_rows | 49505_52154_1_not_null | CHECK |  |  |
| forge.import_batch_rows | 49505_52154_2_not_null | CHECK |  |  |
| forge.import_batch_rows | 49505_52154_3_not_null | CHECK |  |  |
| forge.import_batch_rows | 49505_52154_4_not_null | CHECK |  |  |
| forge.import_batch_rows | 49505_52154_6_not_null | CHECK |  |  |
| forge.import_batch_rows | 49505_52154_7_not_null | CHECK |  |  |
| forge.import_batch_rows | 49505_52154_8_not_null | CHECK |  |  |
| forge.import_batch_rows | 49505_52154_9_not_null | CHECK |  |  |
| forge.import_batch_rows | import_batch_rows_import_batch_id_fkey | FOREIGN KEY | import_batch_id | forge.import_batches.id |
| forge.import_batch_rows | import_batch_rows_import_batch_id_row_number_key | UNIQUE | import_batch_id | forge.import_batch_rows.import_batch_id |
| forge.import_batch_rows | import_batch_rows_import_batch_id_row_number_key | UNIQUE | row_number | forge.import_batch_rows.row_number |
| forge.import_batch_rows | import_batch_rows_import_batch_id_row_number_key | UNIQUE | import_batch_id | forge.import_batch_rows.row_number |
| forge.import_batch_rows | import_batch_rows_import_batch_id_row_number_key | UNIQUE | row_number | forge.import_batch_rows.import_batch_id |
| forge.import_batch_rows | import_batch_rows_pkey | PRIMARY KEY | id | forge.import_batch_rows.id |
| forge.import_batches | 49505_52125_10_not_null | CHECK |  |  |
| forge.import_batches | 49505_52125_11_not_null | CHECK |  |  |
| forge.import_batches | 49505_52125_12_not_null | CHECK |  |  |
| forge.import_batches | 49505_52125_16_not_null | CHECK |  |  |
| forge.import_batches | 49505_52125_17_not_null | CHECK |  |  |
| forge.import_batches | 49505_52125_1_not_null | CHECK |  |  |
| forge.import_batches | 49505_52125_2_not_null | CHECK |  |  |
| forge.import_batches | 49505_52125_3_not_null | CHECK |  |  |
| forge.import_batches | 49505_52125_4_not_null | CHECK |  |  |
| forge.import_batches | 49505_52125_7_not_null | CHECK |  |  |
| forge.import_batches | 49505_52125_9_not_null | CHECK |  |  |
| forge.import_batches | import_batches_counts_non_negative | CHECK |  | forge.import_batches.success_count |
| forge.import_batches | import_batches_counts_non_negative | CHECK |  | forge.import_batches.processed_count |
| forge.import_batches | import_batches_counts_non_negative | CHECK |  | forge.import_batches.row_count |
| forge.import_batches | import_batches_counts_non_negative | CHECK |  | forge.import_batches.error_count |
| forge.import_batches | import_batches_initiated_by_fkey | FOREIGN KEY | initiated_by | forge.profiles.id |
| forge.import_batches | import_batches_pkey | PRIMARY KEY | id | forge.import_batches.id |
| forge.import_batches | import_batches_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.invitations | 49505_50142_13_not_null | CHECK |  |  |
| forge.invitations | 49505_50142_1_not_null | CHECK |  |  |
| forge.invitations | 49505_50142_2_not_null | CHECK |  |  |
| forge.invitations | 49505_50142_3_not_null | CHECK |  |  |
| forge.invitations | 49505_50142_4_not_null | CHECK |  |  |
| forge.invitations | 49505_50142_5_not_null | CHECK |  |  |
| forge.invitations | 49505_50142_6_not_null | CHECK |  |  |
| forge.invitations | 49505_50142_7_not_null | CHECK |  |  |
| forge.invitations | 49505_50142_8_not_null | CHECK |  |  |
| forge.invitations | invitations_accepted_by_fkey | FOREIGN KEY | accepted_by | forge.profiles.id |
| forge.invitations | invitations_email_lowercase | CHECK |  | forge.invitations.email |
| forge.invitations | invitations_invited_by_fkey | FOREIGN KEY | invited_by | forge.profiles.id |
| forge.invitations | invitations_pkey | PRIMARY KEY | id | forge.invitations.id |
| forge.invitations | invitations_revoked_by_fkey | FOREIGN KEY | revoked_by | forge.profiles.id |
| forge.invitations | invitations_status_check | CHECK |  | forge.invitations.status |
| forge.invitations | invitations_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.invitations | invitations_token_hash_key | UNIQUE | token_hash | forge.invitations.token_hash |
| forge.job_alerts | 49505_50967_1_not_null | CHECK |  |  |
| forge.job_alerts | 49505_50967_2_not_null | CHECK |  |  |
| forge.job_alerts | 49505_50967_4_not_null | CHECK |  |  |
| forge.job_alerts | 49505_50967_5_not_null | CHECK |  |  |
| forge.job_alerts | 49505_50967_6_not_null | CHECK |  |  |
| forge.job_alerts | 49505_50967_7_not_null | CHECK |  |  |
| forge.job_alerts | 49505_50967_8_not_null | CHECK |  |  |
| forge.job_alerts | job_alerts_pkey | PRIMARY KEY | id | forge.job_alerts.id |
| forge.job_alerts | job_alerts_student_placement_profile_id_fkey | FOREIGN KEY | student_placement_profile_id | forge.student_placement_profiles.id |
| forge.mentee_profiles | 49505_51197_1_not_null | CHECK |  |  |
| forge.mentee_profiles | 49505_51197_2_not_null | CHECK |  |  |
| forge.mentee_profiles | 49505_51197_3_not_null | CHECK |  |  |
| forge.mentee_profiles | 49505_51197_5_not_null | CHECK |  |  |
| forge.mentee_profiles | 49505_51197_6_not_null | CHECK |  |  |
| forge.mentee_profiles | 49505_51197_7_not_null | CHECK |  |  |
| forge.mentee_profiles | 49505_51197_8_not_null | CHECK |  |  |
| forge.mentee_profiles | mentee_profiles_pkey | PRIMARY KEY | id | forge.mentee_profiles.id |
| forge.mentee_profiles | mentee_profiles_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.mentee_profiles | mentee_profiles_tenant_id_user_id_key | UNIQUE | tenant_id | forge.mentee_profiles.user_id |
| forge.mentee_profiles | mentee_profiles_tenant_id_user_id_key | UNIQUE | user_id | forge.mentee_profiles.user_id |
| forge.mentee_profiles | mentee_profiles_tenant_id_user_id_key | UNIQUE | user_id | forge.mentee_profiles.tenant_id |
| forge.mentee_profiles | mentee_profiles_tenant_id_user_id_key | UNIQUE | tenant_id | forge.mentee_profiles.tenant_id |
| forge.mentee_profiles | mentee_profiles_user_id_fkey | FOREIGN KEY | user_id | forge.profiles.id |
| forge.mentor_availability | 49505_51475_1_not_null | CHECK |  |  |
| forge.mentor_availability | 49505_51475_2_not_null | CHECK |  |  |
| forge.mentor_availability | 49505_51475_3_not_null | CHECK |  |  |
| forge.mentor_availability | 49505_51475_4_not_null | CHECK |  |  |
| forge.mentor_availability | 49505_51475_5_not_null | CHECK |  |  |
| forge.mentor_availability | 49505_51475_6_not_null | CHECK |  |  |
| forge.mentor_availability | 49505_51475_7_not_null | CHECK |  |  |
| forge.mentor_availability | 49505_51475_8_not_null | CHECK |  |  |
| forge.mentor_availability | 49505_51475_9_not_null | CHECK |  |  |
| forge.mentor_availability | mentor_availability_mentor_profile_id_fkey | FOREIGN KEY | mentor_profile_id | forge.mentor_profiles.id |
| forge.mentor_availability | mentor_availability_pkey | PRIMARY KEY | id | forge.mentor_availability.id |
| forge.mentor_calendar_auth | 49505_51493_10_not_null | CHECK |  |  |
| forge.mentor_calendar_auth | 49505_51493_11_not_null | CHECK |  |  |
| forge.mentor_calendar_auth | 49505_51493_1_not_null | CHECK |  |  |
| forge.mentor_calendar_auth | 49505_51493_2_not_null | CHECK |  |  |
| forge.mentor_calendar_auth | 49505_51493_3_not_null | CHECK |  |  |
| forge.mentor_calendar_auth | 49505_51493_4_not_null | CHECK |  |  |
| forge.mentor_calendar_auth | 49505_51493_9_not_null | CHECK |  |  |
| forge.mentor_calendar_auth | mentor_calendar_auth_mentor_profile_id_fkey | FOREIGN KEY | mentor_profile_id | forge.mentor_profiles.id |
| forge.mentor_calendar_auth | mentor_calendar_auth_mentor_profile_id_provider_key | UNIQUE | mentor_profile_id | forge.mentor_calendar_auth.mentor_profile_id |
| forge.mentor_calendar_auth | mentor_calendar_auth_mentor_profile_id_provider_key | UNIQUE | mentor_profile_id | forge.mentor_calendar_auth.provider |
| forge.mentor_calendar_auth | mentor_calendar_auth_mentor_profile_id_provider_key | UNIQUE | provider | forge.mentor_calendar_auth.provider |
| forge.mentor_calendar_auth | mentor_calendar_auth_mentor_profile_id_provider_key | UNIQUE | provider | forge.mentor_calendar_auth.mentor_profile_id |
| forge.mentor_calendar_auth | mentor_calendar_auth_pkey | PRIMARY KEY | id | forge.mentor_calendar_auth.id |
| forge.mentor_profiles | 49505_51169_10_not_null | CHECK |  |  |
| forge.mentor_profiles | 49505_51169_11_not_null | CHECK |  |  |
| forge.mentor_profiles | 49505_51169_1_not_null | CHECK |  |  |
| forge.mentor_profiles | 49505_51169_2_not_null | CHECK |  |  |
| forge.mentor_profiles | 49505_51169_3_not_null | CHECK |  |  |
| forge.mentor_profiles | 49505_51169_5_not_null | CHECK |  |  |
| forge.mentor_profiles | 49505_51169_7_not_null | CHECK |  |  |
| forge.mentor_profiles | 49505_51169_9_not_null | CHECK |  |  |
| forge.mentor_profiles | mentor_profiles_pkey | PRIMARY KEY | id | forge.mentor_profiles.id |
| forge.mentor_profiles | mentor_profiles_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.mentor_profiles | mentor_profiles_tenant_id_user_id_key | UNIQUE | tenant_id | forge.mentor_profiles.user_id |
| forge.mentor_profiles | mentor_profiles_tenant_id_user_id_key | UNIQUE | tenant_id | forge.mentor_profiles.tenant_id |
| forge.mentor_profiles | mentor_profiles_tenant_id_user_id_key | UNIQUE | user_id | forge.mentor_profiles.tenant_id |
| forge.mentor_profiles | mentor_profiles_tenant_id_user_id_key | UNIQUE | user_id | forge.mentor_profiles.user_id |
| forge.mentor_profiles | mentor_profiles_user_id_fkey | FOREIGN KEY | user_id | forge.profiles.id |
| forge.mentorship_appointments | 49505_51329_1_not_null | CHECK |  |  |
| forge.mentorship_appointments | 49505_51329_2_not_null | CHECK |  |  |
| forge.mentorship_appointments | 49505_51329_3_not_null | CHECK |  |  |
| forge.mentorship_appointments | 49505_51329_5_not_null | CHECK |  |  |
| forge.mentorship_appointments | 49505_51329_8_not_null | CHECK |  |  |
| forge.mentorship_appointments | 49505_51329_9_not_null | CHECK |  |  |
| forge.mentorship_appointments | mentorship_appointments_pkey | PRIMARY KEY | id | forge.mentorship_appointments.id |
| forge.mentorship_appointments | mentorship_appointments_relationship_id_fkey | FOREIGN KEY | relationship_id | forge.mentorship_relationships.id |
| forge.mentorship_feedback | 49505_51346_1_not_null | CHECK |  |  |
| forge.mentorship_feedback | 49505_51346_2_not_null | CHECK |  |  |
| forge.mentorship_feedback | 49505_51346_3_not_null | CHECK |  |  |
| forge.mentorship_feedback | 49505_51346_4_not_null | CHECK |  |  |
| forge.mentorship_feedback | 49505_51346_7_not_null | CHECK |  |  |
| forge.mentorship_feedback | mentorship_feedback_from_user_id_fkey | FOREIGN KEY | from_user_id | forge.profiles.id |
| forge.mentorship_feedback | mentorship_feedback_pkey | PRIMARY KEY | id | forge.mentorship_feedback.id |
| forge.mentorship_feedback | mentorship_feedback_relationship_id_fkey | FOREIGN KEY | relationship_id | forge.mentorship_relationships.id |
| forge.mentorship_feedback | mentorship_feedback_to_user_id_fkey | FOREIGN KEY | to_user_id | forge.profiles.id |
| forge.mentorship_goals | 49505_51372_1_not_null | CHECK |  |  |
| forge.mentorship_goals | 49505_51372_2_not_null | CHECK |  |  |
| forge.mentorship_goals | 49505_51372_3_not_null | CHECK |  |  |
| forge.mentorship_goals | 49505_51372_5_not_null | CHECK |  |  |
| forge.mentorship_goals | 49505_51372_8_not_null | CHECK |  |  |
| forge.mentorship_goals | 49505_51372_9_not_null | CHECK |  |  |
| forge.mentorship_goals | mentorship_goals_created_by_fkey | FOREIGN KEY | created_by | forge.profiles.id |
| forge.mentorship_goals | mentorship_goals_pkey | PRIMARY KEY | id | forge.mentorship_goals.id |
| forge.mentorship_goals | mentorship_goals_relationship_id_fkey | FOREIGN KEY | relationship_id | forge.mentorship_relationships.id |
| forge.mentorship_messages | 49505_51394_1_not_null | CHECK |  |  |
| forge.mentorship_messages | 49505_51394_2_not_null | CHECK |  |  |
| forge.mentorship_messages | 49505_51394_3_not_null | CHECK |  |  |
| forge.mentorship_messages | 49505_51394_4_not_null | CHECK |  |  |
| forge.mentorship_messages | 49505_51394_5_not_null | CHECK |  |  |
| forge.mentorship_messages | 49505_51394_6_not_null | CHECK |  |  |
| forge.mentorship_messages | mentorship_messages_pkey | PRIMARY KEY | id | forge.mentorship_messages.id |
| forge.mentorship_messages | mentorship_messages_relationship_id_fkey | FOREIGN KEY | relationship_id | forge.mentorship_relationships.id |
| forge.mentorship_messages | mentorship_messages_sender_id_fkey | FOREIGN KEY | sender_id | forge.profiles.id |
| forge.mentorship_plans | 49505_51416_10_not_null | CHECK |  |  |
| forge.mentorship_plans | 49505_51416_1_not_null | CHECK |  |  |
| forge.mentorship_plans | 49505_51416_2_not_null | CHECK |  |  |
| forge.mentorship_plans | 49505_51416_3_not_null | CHECK |  |  |
| forge.mentorship_plans | 49505_51416_7_not_null | CHECK |  |  |
| forge.mentorship_plans | 49505_51416_9_not_null | CHECK |  |  |
| forge.mentorship_plans | mentorship_plans_created_by_fkey | FOREIGN KEY | created_by | forge.profiles.id |
| forge.mentorship_plans | mentorship_plans_pkey | PRIMARY KEY | id | forge.mentorship_plans.id |
| forge.mentorship_plans | mentorship_plans_relationship_id_fkey | FOREIGN KEY | relationship_id | forge.mentorship_relationships.id |
| forge.mentorship_programs | 49505_51138_11_not_null | CHECK |  |  |
| forge.mentorship_programs | 49505_51138_12_not_null | CHECK |  |  |
| forge.mentorship_programs | 49505_51138_1_not_null | CHECK |  |  |
| forge.mentorship_programs | 49505_51138_2_not_null | CHECK |  |  |
| forge.mentorship_programs | 49505_51138_4_not_null | CHECK |  |  |
| forge.mentorship_programs | 49505_51138_6_not_null | CHECK |  |  |
| forge.mentorship_programs | 49505_51138_8_not_null | CHECK |  |  |
| forge.mentorship_programs | 49505_51138_9_not_null | CHECK |  |  |
| forge.mentorship_programs | mentorship_programs_created_by_fkey | FOREIGN KEY | created_by | forge.profiles.id |
| forge.mentorship_programs | mentorship_programs_pkey | PRIMARY KEY | id | forge.mentorship_programs.id |
| forge.mentorship_programs | mentorship_programs_program_id_fkey | FOREIGN KEY | program_id | forge.programs.id |
| forge.mentorship_programs | mentorship_programs_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.mentorship_progress | 49505_51438_1_not_null | CHECK |  |  |
| forge.mentorship_progress | 49505_51438_2_not_null | CHECK |  |  |
| forge.mentorship_progress | 49505_51438_3_not_null | CHECK |  |  |
| forge.mentorship_progress | 49505_51438_4_not_null | CHECK |  |  |
| forge.mentorship_progress | 49505_51438_7_not_null | CHECK |  |  |
| forge.mentorship_progress | 49505_51438_8_not_null | CHECK |  |  |
| forge.mentorship_progress | mentorship_progress_goal_id_fkey | FOREIGN KEY | goal_id | forge.mentorship_goals.id |
| forge.mentorship_progress | mentorship_progress_pkey | PRIMARY KEY | id | forge.mentorship_progress.id |
| forge.mentorship_relationships | 49505_51289_1_not_null | CHECK |  |  |
| forge.mentorship_relationships | 49505_51289_2_not_null | CHECK |  |  |
| forge.mentorship_relationships | 49505_51289_3_not_null | CHECK |  |  |
| forge.mentorship_relationships | 49505_51289_6_not_null | CHECK |  |  |
| forge.mentorship_relationships | 49505_51289_7_not_null | CHECK |  |  |
| forge.mentorship_relationships | mentorship_relationships_mentorship_id_fkey | FOREIGN KEY | mentorship_id | forge.mentorships.id |
| forge.mentorship_relationships | mentorship_relationships_pkey | PRIMARY KEY | id | forge.mentorship_relationships.id |
| forge.mentorship_requests | 49505_51223_10_not_null | CHECK |  |  |
| forge.mentorship_requests | 49505_51223_11_not_null | CHECK |  |  |
| forge.mentorship_requests | 49505_51223_1_not_null | CHECK |  |  |
| forge.mentorship_requests | 49505_51223_2_not_null | CHECK |  |  |
| forge.mentorship_requests | 49505_51223_3_not_null | CHECK |  |  |
| forge.mentorship_requests | 49505_51223_4_not_null | CHECK |  |  |
| forge.mentorship_requests | 49505_51223_5_not_null | CHECK |  |  |
| forge.mentorship_requests | 49505_51223_6_not_null | CHECK |  |  |
| forge.mentorship_requests | mentorship_requests_mentorship_program_id_fkey | FOREIGN KEY | mentorship_program_id | forge.mentorship_programs.id |
| forge.mentorship_requests | mentorship_requests_pkey | PRIMARY KEY | id | forge.mentorship_requests.id |
| forge.mentorship_requests | mentorship_requests_requested_user_id_fkey | FOREIGN KEY | requested_user_id | forge.profiles.id |
| forge.mentorship_requests | mentorship_requests_requester_id_fkey | FOREIGN KEY | requester_id | forge.profiles.id |
| forge.mentorship_requests | mentorship_requests_responded_by_fkey | FOREIGN KEY | responded_by | forge.profiles.id |
| forge.mentorship_session_feedback | 49505_51455_1_not_null | CHECK |  |  |
| forge.mentorship_session_feedback | 49505_51455_2_not_null | CHECK |  |  |
| forge.mentorship_session_feedback | 49505_51455_3_not_null | CHECK |  |  |
| forge.mentorship_session_feedback | 49505_51455_6_not_null | CHECK |  |  |
| forge.mentorship_session_feedback | mentorship_session_feedback_from_user_id_fkey | FOREIGN KEY | from_user_id | forge.profiles.id |
| forge.mentorship_session_feedback | mentorship_session_feedback_pkey | PRIMARY KEY | id | forge.mentorship_session_feedback.id |
| forge.mentorship_session_feedback | mentorship_session_feedback_session_id_fkey | FOREIGN KEY | session_id | forge.mentorship_sessions.id |
| forge.mentorship_sessions | 49505_51306_10_not_null | CHECK |  |  |
| forge.mentorship_sessions | 49505_51306_1_not_null | CHECK |  |  |
| forge.mentorship_sessions | 49505_51306_2_not_null | CHECK |  |  |
| forge.mentorship_sessions | 49505_51306_3_not_null | CHECK |  |  |
| forge.mentorship_sessions | 49505_51306_5_not_null | CHECK |  |  |
| forge.mentorship_sessions | 49505_51306_9_not_null | CHECK |  |  |
| forge.mentorship_sessions | mentorship_sessions_created_by_fkey | FOREIGN KEY | created_by | forge.profiles.id |
| forge.mentorship_sessions | mentorship_sessions_pkey | PRIMARY KEY | id | forge.mentorship_sessions.id |
| forge.mentorship_sessions | mentorship_sessions_relationship_id_fkey | FOREIGN KEY | relationship_id | forge.mentorship_relationships.id |
| forge.mentorships | 49505_51257_1_not_null | CHECK |  |  |
| forge.mentorships | 49505_51257_2_not_null | CHECK |  |  |
| forge.mentorships | 49505_51257_3_not_null | CHECK |  |  |
| forge.mentorships | 49505_51257_4_not_null | CHECK |  |  |
| forge.mentorships | 49505_51257_5_not_null | CHECK |  |  |
| forge.mentorships | 49505_51257_8_not_null | CHECK |  |  |
| forge.mentorships | 49505_51257_9_not_null | CHECK |  |  |
| forge.mentorships | mentorships_mentee_id_fkey | FOREIGN KEY | mentee_id | forge.profiles.id |
| forge.mentorships | mentorships_mentor_id_fkey | FOREIGN KEY | mentor_id | forge.profiles.id |
| forge.mentorships | mentorships_mentorship_program_id_fkey | FOREIGN KEY | mentorship_program_id | forge.mentorship_programs.id |
| forge.mentorships | mentorships_mentorship_program_id_mentor_id_mentee_id_key | UNIQUE | mentee_id | forge.mentorships.mentee_id |
| forge.mentorships | mentorships_mentorship_program_id_mentor_id_mentee_id_key | UNIQUE | mentee_id | forge.mentorships.mentorship_program_id |
| forge.mentorships | mentorships_mentorship_program_id_mentor_id_mentee_id_key | UNIQUE | mentor_id | forge.mentorships.mentorship_program_id |
| forge.mentorships | mentorships_mentorship_program_id_mentor_id_mentee_id_key | UNIQUE | mentorship_program_id | forge.mentorships.mentor_id |
| forge.mentorships | mentorships_mentorship_program_id_mentor_id_mentee_id_key | UNIQUE | mentor_id | forge.mentorships.mentor_id |
| forge.mentorships | mentorships_mentorship_program_id_mentor_id_mentee_id_key | UNIQUE | mentee_id | forge.mentorships.mentor_id |
| forge.mentorships | mentorships_mentorship_program_id_mentor_id_mentee_id_key | UNIQUE | mentorship_program_id | forge.mentorships.mentee_id |
| forge.mentorships | mentorships_mentorship_program_id_mentor_id_mentee_id_key | UNIQUE | mentor_id | forge.mentorships.mentee_id |
| forge.mentorships | mentorships_mentorship_program_id_mentor_id_mentee_id_key | UNIQUE | mentorship_program_id | forge.mentorships.mentorship_program_id |
| forge.mentorships | mentorships_pkey | PRIMARY KEY | id | forge.mentorships.id |
| forge.messages | 49505_51728_1_not_null | CHECK |  |  |
| forge.messages | 49505_51728_2_not_null | CHECK |  |  |
| forge.messages | 49505_51728_3_not_null | CHECK |  |  |
| forge.messages | 49505_51728_4_not_null | CHECK |  |  |
| forge.messages | 49505_51728_5_not_null | CHECK |  |  |
| forge.messages | 49505_51728_6_not_null | CHECK |  |  |
| forge.messages | messages_conversation_id_fkey | FOREIGN KEY | conversation_id | forge.conversations.id |
| forge.messages | messages_pkey | PRIMARY KEY | id | forge.messages.id |
| forge.messages | messages_sender_id_fkey | FOREIGN KEY | sender_id | forge.profiles.id |
| forge.module_catalog | 49505_49839_1_not_null | CHECK |  |  |
| forge.module_catalog | 49505_49839_2_not_null | CHECK |  |  |
| forge.module_catalog | 49505_49839_3_not_null | CHECK |  |  |
| forge.module_catalog | 49505_49839_5_not_null | CHECK |  |  |
| forge.module_catalog | 49505_49839_6_not_null | CHECK |  |  |
| forge.module_catalog | module_catalog_module_key_key | UNIQUE | module_key | forge.module_catalog.module_key |
| forge.module_catalog | module_catalog_pkey | PRIMARY KEY | id | forge.module_catalog.id |
| forge.module_templates | 49505_52276_10_not_null | CHECK |  |  |
| forge.module_templates | 49505_52276_1_not_null | CHECK |  |  |
| forge.module_templates | 49505_52276_2_not_null | CHECK |  |  |
| forge.module_templates | 49505_52276_3_not_null | CHECK |  |  |
| forge.module_templates | 49505_52276_4_not_null | CHECK |  |  |
| forge.module_templates | 49505_52276_6_not_null | CHECK |  |  |
| forge.module_templates | 49505_52276_7_not_null | CHECK |  |  |
| forge.module_templates | 49505_52276_8_not_null | CHECK |  |  |
| forge.module_templates | 49505_52276_9_not_null | CHECK |  |  |
| forge.module_templates | module_templates_module_key_fkey | FOREIGN KEY | module_key | forge.module_catalog.module_key |
| forge.module_templates | module_templates_pkey | PRIMARY KEY | id | forge.module_templates.id |
| forge.module_templates | module_templates_template_key_key | UNIQUE | template_key | forge.module_templates.template_key |
| forge.networking_group_members | 49505_50630_1_not_null | CHECK |  |  |
| forge.networking_group_members | 49505_50630_2_not_null | CHECK |  |  |
| forge.networking_group_members | 49505_50630_3_not_null | CHECK |  |  |
| forge.networking_group_members | 49505_50630_4_not_null | CHECK |  |  |
| forge.networking_group_members | 49505_50630_5_not_null | CHECK |  |  |
| forge.networking_group_members | 49505_50630_6_not_null | CHECK |  |  |
| forge.networking_group_members | 49505_50630_7_not_null | CHECK |  |  |
| forge.networking_group_members | networking_group_members_networking_group_id_fkey | FOREIGN KEY | networking_group_id | forge.networking_groups.id |
| forge.networking_group_members | networking_group_members_networking_group_id_user_id_key | UNIQUE | networking_group_id | forge.networking_group_members.networking_group_id |
| forge.networking_group_members | networking_group_members_networking_group_id_user_id_key | UNIQUE | user_id | forge.networking_group_members.networking_group_id |
| forge.networking_group_members | networking_group_members_networking_group_id_user_id_key | UNIQUE | networking_group_id | forge.networking_group_members.user_id |
| forge.networking_group_members | networking_group_members_networking_group_id_user_id_key | UNIQUE | user_id | forge.networking_group_members.user_id |
| forge.networking_group_members | networking_group_members_pkey | PRIMARY KEY | id | forge.networking_group_members.id |
| forge.networking_group_members | networking_group_members_user_id_fkey | FOREIGN KEY | user_id | forge.profiles.id |
| forge.networking_groups | 49505_50608_1_not_null | CHECK |  |  |
| forge.networking_groups | 49505_50608_2_not_null | CHECK |  |  |
| forge.networking_groups | 49505_50608_3_not_null | CHECK |  |  |
| forge.networking_groups | 49505_50608_5_not_null | CHECK |  |  |
| forge.networking_groups | 49505_50608_6_not_null | CHECK |  |  |
| forge.networking_groups | 49505_50608_7_not_null | CHECK |  |  |
| forge.networking_groups | networking_groups_created_by_fkey | FOREIGN KEY | created_by | forge.profiles.id |
| forge.networking_groups | networking_groups_pkey | PRIMARY KEY | id | forge.networking_groups.id |
| forge.networking_groups | networking_groups_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.notification_delivery_log | 49505_51950_11_not_null | CHECK |  |  |
| forge.notification_delivery_log | 49505_51950_12_not_null | CHECK |  |  |
| forge.notification_delivery_log | 49505_51950_1_not_null | CHECK |  |  |
| forge.notification_delivery_log | 49505_51950_2_not_null | CHECK |  |  |
| forge.notification_delivery_log | 49505_51950_3_not_null | CHECK |  |  |
| forge.notification_delivery_log | 49505_51950_5_not_null | CHECK |  |  |
| forge.notification_delivery_log | notification_delivery_log_notification_id_fkey | FOREIGN KEY | notification_id | forge.notifications.id |
| forge.notification_delivery_log | notification_delivery_log_pkey | PRIMARY KEY | id | forge.notification_delivery_log.id |
| forge.notification_digest_queue | 49505_51967_10_not_null | CHECK |  |  |
| forge.notification_digest_queue | 49505_51967_1_not_null | CHECK |  |  |
| forge.notification_digest_queue | 49505_51967_2_not_null | CHECK |  |  |
| forge.notification_digest_queue | 49505_51967_3_not_null | CHECK |  |  |
| forge.notification_digest_queue | 49505_51967_4_not_null | CHECK |  |  |
| forge.notification_digest_queue | 49505_51967_5_not_null | CHECK |  |  |
| forge.notification_digest_queue | 49505_51967_7_not_null | CHECK |  |  |
| forge.notification_digest_queue | 49505_51967_9_not_null | CHECK |  |  |
| forge.notification_digest_queue | notification_digest_queue_pkey | PRIMARY KEY | id | forge.notification_digest_queue.id |
| forge.notification_digest_queue | notification_digest_queue_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.notification_digest_queue | notification_digest_queue_user_id_fkey | FOREIGN KEY | user_id | forge.profiles.id |
| forge.notification_digests | 49505_51990_10_not_null | CHECK |  |  |
| forge.notification_digests | 49505_51990_1_not_null | CHECK |  |  |
| forge.notification_digests | 49505_51990_2_not_null | CHECK |  |  |
| forge.notification_digests | 49505_51990_3_not_null | CHECK |  |  |
| forge.notification_digests | 49505_51990_4_not_null | CHECK |  |  |
| forge.notification_digests | 49505_51990_5_not_null | CHECK |  |  |
| forge.notification_digests | 49505_51990_8_not_null | CHECK |  |  |
| forge.notification_digests | 49505_51990_9_not_null | CHECK |  |  |
| forge.notification_digests | notification_digests_pkey | PRIMARY KEY | id | forge.notification_digests.id |
| forge.notification_digests | notification_digests_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.notification_digests | notification_digests_tenant_id_user_id_digest_type_key | UNIQUE | tenant_id | forge.notification_digests.tenant_id |
| forge.notification_digests | notification_digests_tenant_id_user_id_digest_type_key | UNIQUE | digest_type | forge.notification_digests.user_id |
| forge.notification_digests | notification_digests_tenant_id_user_id_digest_type_key | UNIQUE | user_id | forge.notification_digests.user_id |
| forge.notification_digests | notification_digests_tenant_id_user_id_digest_type_key | UNIQUE | tenant_id | forge.notification_digests.user_id |
| forge.notification_digests | notification_digests_tenant_id_user_id_digest_type_key | UNIQUE | digest_type | forge.notification_digests.tenant_id |
| forge.notification_digests | notification_digests_tenant_id_user_id_digest_type_key | UNIQUE | user_id | forge.notification_digests.tenant_id |
| forge.notification_digests | notification_digests_tenant_id_user_id_digest_type_key | UNIQUE | digest_type | forge.notification_digests.digest_type |
| forge.notification_digests | notification_digests_tenant_id_user_id_digest_type_key | UNIQUE | user_id | forge.notification_digests.digest_type |
| forge.notification_digests | notification_digests_tenant_id_user_id_digest_type_key | UNIQUE | tenant_id | forge.notification_digests.digest_type |
| forge.notification_digests | notification_digests_user_id_fkey | FOREIGN KEY | user_id | forge.profiles.id |
| forge.notification_events | 49505_51926_1_not_null | CHECK |  |  |
| forge.notification_events | 49505_51926_2_not_null | CHECK |  |  |
| forge.notification_events | 49505_51926_3_not_null | CHECK |  |  |
| forge.notification_events | 49505_51926_4_not_null | CHECK |  |  |
| forge.notification_events | 49505_51926_5_not_null | CHECK |  |  |
| forge.notification_events | 49505_51926_8_not_null | CHECK |  |  |
| forge.notification_events | 49505_51926_9_not_null | CHECK |  |  |
| forge.notification_events | notification_events_pkey | PRIMARY KEY | id | forge.notification_events.id |
| forge.notification_events | notification_events_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.notification_events | notification_events_triggered_by_fkey | FOREIGN KEY | triggered_by | forge.profiles.id |
| forge.notification_preferences | 49505_51901_10_not_null | CHECK |  |  |
| forge.notification_preferences | 49505_51901_1_not_null | CHECK |  |  |
| forge.notification_preferences | 49505_51901_2_not_null | CHECK |  |  |
| forge.notification_preferences | 49505_51901_4_not_null | CHECK |  |  |
| forge.notification_preferences | 49505_51901_6_not_null | CHECK |  |  |
| forge.notification_preferences | 49505_51901_9_not_null | CHECK |  |  |
| forge.notification_preferences | notification_preferences_pkey | PRIMARY KEY | id | forge.notification_preferences.id |
| forge.notification_preferences | notification_preferences_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.notification_preferences | notification_preferences_user_id_fkey | FOREIGN KEY | user_id | forge.profiles.id |
| forge.notification_preferences | notification_preferences_user_id_tenant_id_channel_notifica_key | UNIQUE | notification_type | forge.notification_preferences.user_id |
| forge.notification_preferences | notification_preferences_user_id_tenant_id_channel_notifica_key | UNIQUE | notification_type | forge.notification_preferences.notification_type |
| forge.notification_preferences | notification_preferences_user_id_tenant_id_channel_notifica_key | UNIQUE | channel | forge.notification_preferences.notification_type |
| forge.notification_preferences | notification_preferences_user_id_tenant_id_channel_notifica_key | UNIQUE | tenant_id | forge.notification_preferences.notification_type |
| forge.notification_preferences | notification_preferences_user_id_tenant_id_channel_notifica_key | UNIQUE | user_id | forge.notification_preferences.tenant_id |
| forge.notification_preferences | notification_preferences_user_id_tenant_id_channel_notifica_key | UNIQUE | notification_type | forge.notification_preferences.channel |
| forge.notification_preferences | notification_preferences_user_id_tenant_id_channel_notifica_key | UNIQUE | channel | forge.notification_preferences.channel |
| forge.notification_preferences | notification_preferences_user_id_tenant_id_channel_notifica_key | UNIQUE | tenant_id | forge.notification_preferences.channel |
| forge.notification_preferences | notification_preferences_user_id_tenant_id_channel_notifica_key | UNIQUE | user_id | forge.notification_preferences.notification_type |
| forge.notification_preferences | notification_preferences_user_id_tenant_id_channel_notifica_key | UNIQUE | user_id | forge.notification_preferences.channel |
| forge.notification_preferences | notification_preferences_user_id_tenant_id_channel_notifica_key | UNIQUE | channel | forge.notification_preferences.user_id |
| forge.notification_preferences | notification_preferences_user_id_tenant_id_channel_notifica_key | UNIQUE | tenant_id | forge.notification_preferences.user_id |
| forge.notification_preferences | notification_preferences_user_id_tenant_id_channel_notifica_key | UNIQUE | user_id | forge.notification_preferences.user_id |
| forge.notification_preferences | notification_preferences_user_id_tenant_id_channel_notifica_key | UNIQUE | notification_type | forge.notification_preferences.tenant_id |
| forge.notification_preferences | notification_preferences_user_id_tenant_id_channel_notifica_key | UNIQUE | channel | forge.notification_preferences.tenant_id |
| forge.notification_preferences | notification_preferences_user_id_tenant_id_channel_notifica_key | UNIQUE | tenant_id | forge.notification_preferences.tenant_id |
| forge.notification_provider_configs | 49505_52015_1_not_null | CHECK |  |  |
| forge.notification_provider_configs | 49505_52015_2_not_null | CHECK |  |  |
| forge.notification_provider_configs | 49505_52015_3_not_null | CHECK |  |  |
| forge.notification_provider_configs | 49505_52015_4_not_null | CHECK |  |  |
| forge.notification_provider_configs | 49505_52015_5_not_null | CHECK |  |  |
| forge.notification_provider_configs | 49505_52015_6_not_null | CHECK |  |  |
| forge.notification_provider_configs | 49505_52015_8_not_null | CHECK |  |  |
| forge.notification_provider_configs | 49505_52015_9_not_null | CHECK |  |  |
| forge.notification_provider_configs | notification_provider_configs_created_by_fkey | FOREIGN KEY | created_by | forge.profiles.id |
| forge.notification_provider_configs | notification_provider_configs_pkey | PRIMARY KEY | id | forge.notification_provider_configs.id |
| forge.notification_provider_configs | notification_provider_configs_tenant_id_channel_provider_key | UNIQUE | channel | forge.notification_provider_configs.tenant_id |
| forge.notification_provider_configs | notification_provider_configs_tenant_id_channel_provider_key | UNIQUE | provider | forge.notification_provider_configs.tenant_id |
| forge.notification_provider_configs | notification_provider_configs_tenant_id_channel_provider_key | UNIQUE | tenant_id | forge.notification_provider_configs.provider |
| forge.notification_provider_configs | notification_provider_configs_tenant_id_channel_provider_key | UNIQUE | provider | forge.notification_provider_configs.provider |
| forge.notification_provider_configs | notification_provider_configs_tenant_id_channel_provider_key | UNIQUE | channel | forge.notification_provider_configs.provider |
| forge.notification_provider_configs | notification_provider_configs_tenant_id_channel_provider_key | UNIQUE | tenant_id | forge.notification_provider_configs.tenant_id |
| forge.notification_provider_configs | notification_provider_configs_tenant_id_channel_provider_key | UNIQUE | channel | forge.notification_provider_configs.channel |
| forge.notification_provider_configs | notification_provider_configs_tenant_id_channel_provider_key | UNIQUE | tenant_id | forge.notification_provider_configs.channel |
| forge.notification_provider_configs | notification_provider_configs_tenant_id_channel_provider_key | UNIQUE | provider | forge.notification_provider_configs.channel |
| forge.notification_provider_configs | notification_provider_configs_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.notifications | 49505_51873_10_not_null | CHECK |  |  |
| forge.notifications | 49505_51873_14_not_null | CHECK |  |  |
| forge.notifications | 49505_51873_15_not_null | CHECK |  |  |
| forge.notifications | 49505_51873_1_not_null | CHECK |  |  |
| forge.notifications | 49505_51873_2_not_null | CHECK |  |  |
| forge.notifications | 49505_51873_3_not_null | CHECK |  |  |
| forge.notifications | 49505_51873_4_not_null | CHECK |  |  |
| forge.notifications | 49505_51873_5_not_null | CHECK |  |  |
| forge.notifications | 49505_51873_6_not_null | CHECK |  |  |
| forge.notifications | 49505_51873_8_not_null | CHECK |  |  |
| forge.notifications | 49505_51873_9_not_null | CHECK |  |  |
| forge.notifications | notifications_pkey | PRIMARY KEY | id | forge.notifications.id |
| forge.notifications | notifications_read_consistency | CHECK |  | forge.notifications.read_at |
| forge.notifications | notifications_read_consistency | CHECK |  | forge.notifications.is_read |
| forge.notifications | notifications_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.notifications | notifications_user_id_fkey | FOREIGN KEY | user_id | forge.profiles.id |
| forge.package_features | 49505_49791_1_not_null | CHECK |  |  |
| forge.package_features | 49505_49791_2_not_null | CHECK |  |  |
| forge.package_features | 49505_49791_3_not_null | CHECK |  |  |
| forge.package_features | 49505_49791_4_not_null | CHECK |  |  |
| forge.package_features | package_features_feature_id_fkey | FOREIGN KEY | feature_id | forge.feature_catalog.id |
| forge.package_features | package_features_package_id_feature_id_key | UNIQUE | feature_id | forge.package_features.feature_id |
| forge.package_features | package_features_package_id_feature_id_key | UNIQUE | feature_id | forge.package_features.package_id |
| forge.package_features | package_features_package_id_feature_id_key | UNIQUE | package_id | forge.package_features.package_id |
| forge.package_features | package_features_package_id_feature_id_key | UNIQUE | package_id | forge.package_features.feature_id |
| forge.package_features | package_features_package_id_fkey | FOREIGN KEY | package_id | forge.packages.id |
| forge.package_features | package_features_pkey | PRIMARY KEY | id | forge.package_features.id |
| forge.packages | 49505_49779_1_not_null | CHECK |  |  |
| forge.packages | 49505_49779_2_not_null | CHECK |  |  |
| forge.packages | 49505_49779_3_not_null | CHECK |  |  |
| forge.packages | 49505_49779_5_not_null | CHECK |  |  |
| forge.packages | 49505_49779_6_not_null | CHECK |  |  |
| forge.packages | packages_package_key_key | UNIQUE | package_key | forge.packages.package_key |
| forge.packages | packages_pkey | PRIMARY KEY | id | forge.packages.id |
| forge.permission_catalog | 49505_49714_1_not_null | CHECK |  |  |
| forge.permission_catalog | 49505_49714_2_not_null | CHECK |  |  |
| forge.permission_catalog | 49505_49714_3_not_null | CHECK |  |  |
| forge.permission_catalog | 49505_49714_5_not_null | CHECK |  |  |
| forge.permission_catalog | 49505_49714_6_not_null | CHECK |  |  |
| forge.permission_catalog | permission_catalog_name_key | UNIQUE | name | forge.permission_catalog.name |
| forge.permission_catalog | permission_catalog_pkey | PRIMARY KEY | id | forge.permission_catalog.id |
| forge.placement_drives | 49505_50816_10_not_null | CHECK |  |  |
| forge.placement_drives | 49505_50816_1_not_null | CHECK |  |  |
| forge.placement_drives | 49505_50816_2_not_null | CHECK |  |  |
| forge.placement_drives | 49505_50816_3_not_null | CHECK |  |  |
| forge.placement_drives | 49505_50816_7_not_null | CHECK |  |  |
| forge.placement_drives | 49505_50816_9_not_null | CHECK |  |  |
| forge.placement_drives | placement_drives_created_by_fkey | FOREIGN KEY | created_by | forge.profiles.id |
| forge.placement_drives | placement_drives_pkey | PRIMARY KEY | id | forge.placement_drives.id |
| forge.placement_drives | placement_drives_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.placement_eligibility_overrides | 49505_51023_1_not_null | CHECK |  |  |
| forge.placement_eligibility_overrides | 49505_51023_2_not_null | CHECK |  |  |
| forge.placement_eligibility_overrides | 49505_51023_3_not_null | CHECK |  |  |
| forge.placement_eligibility_overrides | 49505_51023_4_not_null | CHECK |  |  |
| forge.placement_eligibility_overrides | 49505_51023_7_not_null | CHECK |  |  |
| forge.placement_eligibility_overrides | 49505_51023_8_not_null | CHECK |  |  |
| forge.placement_eligibility_overrides | placement_eligibility_overrid_placement_eligibility_rule_i_fkey | FOREIGN KEY | placement_eligibility_rule_id | forge.placement_eligibility_rules.id |
| forge.placement_eligibility_overrides | placement_eligibility_overrid_placement_eligibility_rule_id_key | UNIQUE | placement_eligibility_rule_id | forge.placement_eligibility_overrides.student_placement_profile_id |
| forge.placement_eligibility_overrides | placement_eligibility_overrid_placement_eligibility_rule_id_key | UNIQUE | student_placement_profile_id | forge.placement_eligibility_overrides.student_placement_profile_id |
| forge.placement_eligibility_overrides | placement_eligibility_overrid_placement_eligibility_rule_id_key | UNIQUE | placement_eligibility_rule_id | forge.placement_eligibility_overrides.placement_eligibility_rule_id |
| forge.placement_eligibility_overrides | placement_eligibility_overrid_placement_eligibility_rule_id_key | UNIQUE | student_placement_profile_id | forge.placement_eligibility_overrides.placement_eligibility_rule_id |
| forge.placement_eligibility_overrides | placement_eligibility_overrid_student_placement_profile_id_fkey | FOREIGN KEY | student_placement_profile_id | forge.student_placement_profiles.id |
| forge.placement_eligibility_overrides | placement_eligibility_overrides_created_by_fkey | FOREIGN KEY | created_by | forge.profiles.id |
| forge.placement_eligibility_overrides | placement_eligibility_overrides_pkey | PRIMARY KEY | id | forge.placement_eligibility_overrides.id |
| forge.placement_eligibility_rules | 49505_50864_1_not_null | CHECK |  |  |
| forge.placement_eligibility_rules | 49505_50864_2_not_null | CHECK |  |  |
| forge.placement_eligibility_rules | 49505_50864_3_not_null | CHECK |  |  |
| forge.placement_eligibility_rules | 49505_50864_5_not_null | CHECK |  |  |
| forge.placement_eligibility_rules | 49505_50864_6_not_null | CHECK |  |  |
| forge.placement_eligibility_rules | 49505_50864_8_not_null | CHECK |  |  |
| forge.placement_eligibility_rules | 49505_50864_9_not_null | CHECK |  |  |
| forge.placement_eligibility_rules | placement_eligibility_rules_created_by_fkey | FOREIGN KEY | created_by | forge.profiles.id |
| forge.placement_eligibility_rules | placement_eligibility_rules_pkey | PRIMARY KEY | id | forge.placement_eligibility_rules.id |
| forge.placement_eligibility_rules | placement_eligibility_rules_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.platform_memberships | 49505_49636_1_not_null | CHECK |  |  |
| forge.platform_memberships | 49505_49636_2_not_null | CHECK |  |  |
| forge.platform_memberships | 49505_49636_3_not_null | CHECK |  |  |
| forge.platform_memberships | 49505_49636_4_not_null | CHECK |  |  |
| forge.platform_memberships | 49505_49636_6_not_null | CHECK |  |  |
| forge.platform_memberships | platform_memberships_granted_by_fkey | FOREIGN KEY | granted_by | forge.profiles.id |
| forge.platform_memberships | platform_memberships_pkey | PRIMARY KEY | id | forge.platform_memberships.id |
| forge.platform_memberships | platform_memberships_revoked_by_fkey | FOREIGN KEY | revoked_by | forge.profiles.id |
| forge.platform_memberships | platform_memberships_user_id_fkey | FOREIGN KEY | user_id | forge.profiles.id |
| forge.platform_memberships | platform_memberships_user_id_platform_role_key | UNIQUE | platform_role | forge.platform_memberships.platform_role |
| forge.platform_memberships | platform_memberships_user_id_platform_role_key | UNIQUE | user_id | forge.platform_memberships.user_id |
| forge.platform_memberships | platform_memberships_user_id_platform_role_key | UNIQUE | user_id | forge.platform_memberships.platform_role |
| forge.platform_memberships | platform_memberships_user_id_platform_role_key | UNIQUE | platform_role | forge.platform_memberships.user_id |
| forge.profile_achievements | 49505_50306_10_not_null | CHECK |  |  |
| forge.profile_achievements | 49505_50306_1_not_null | CHECK |  |  |
| forge.profile_achievements | 49505_50306_2_not_null | CHECK |  |  |
| forge.profile_achievements | 49505_50306_3_not_null | CHECK |  |  |
| forge.profile_achievements | 49505_50306_8_not_null | CHECK |  |  |
| forge.profile_achievements | 49505_50306_9_not_null | CHECK |  |  |
| forge.profile_achievements | profile_achievements_pkey | PRIMARY KEY | id | forge.profile_achievements.id |
| forge.profile_achievements | profile_achievements_profile_id_fkey | FOREIGN KEY | profile_id | forge.profiles.id |
| forge.profile_achievements | profile_achievements_visibility_check | CHECK |  | forge.profile_achievements.visibility |
| forge.profile_approval_workflow | 49505_50031_10_not_null | CHECK |  |  |
| forge.profile_approval_workflow | 49505_50031_1_not_null | CHECK |  |  |
| forge.profile_approval_workflow | 49505_50031_2_not_null | CHECK |  |  |
| forge.profile_approval_workflow | 49505_50031_3_not_null | CHECK |  |  |
| forge.profile_approval_workflow | 49505_50031_4_not_null | CHECK |  |  |
| forge.profile_approval_workflow | 49505_50031_6_not_null | CHECK |  |  |
| forge.profile_approval_workflow | 49505_50031_7_not_null | CHECK |  |  |
| forge.profile_approval_workflow | 49505_50031_9_not_null | CHECK |  |  |
| forge.profile_approval_workflow | profile_approval_workflow_pkey | PRIMARY KEY | id | forge.profile_approval_workflow.id |
| forge.profile_approval_workflow | profile_approval_workflow_profile_id_fkey | FOREIGN KEY | profile_id | forge.profiles.id |
| forge.profile_approval_workflow | profile_approval_workflow_requested_by_fkey | FOREIGN KEY | requested_by | forge.profiles.id |
| forge.profile_approval_workflow | profile_approval_workflow_reviewed_by_fkey | FOREIGN KEY | reviewed_by | forge.profiles.id |
| forge.profile_approval_workflow | profile_approval_workflow_status_check | CHECK |  | forge.profile_approval_workflow.status |
| forge.profile_approval_workflow | profile_approval_workflow_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.profile_bookmarks | 49505_50343_1_not_null | CHECK |  |  |
| forge.profile_bookmarks | 49505_50343_2_not_null | CHECK |  |  |
| forge.profile_bookmarks | 49505_50343_3_not_null | CHECK |  |  |
| forge.profile_bookmarks | 49505_50343_4_not_null | CHECK |  |  |
| forge.profile_bookmarks | 49505_50343_5_not_null | CHECK |  |  |
| forge.profile_bookmarks | profile_bookmarks_bookmarked_profile_id_fkey | FOREIGN KEY | bookmarked_profile_id | forge.profiles.id |
| forge.profile_bookmarks | profile_bookmarks_no_self | CHECK |  | forge.profile_bookmarks.profile_id |
| forge.profile_bookmarks | profile_bookmarks_no_self | CHECK |  | forge.profile_bookmarks.bookmarked_profile_id |
| forge.profile_bookmarks | profile_bookmarks_pkey | PRIMARY KEY | id | forge.profile_bookmarks.id |
| forge.profile_bookmarks | profile_bookmarks_profile_id_bookmarked_profile_id_key | UNIQUE | profile_id | forge.profile_bookmarks.bookmarked_profile_id |
| forge.profile_bookmarks | profile_bookmarks_profile_id_bookmarked_profile_id_key | UNIQUE | bookmarked_profile_id | forge.profile_bookmarks.profile_id |
| forge.profile_bookmarks | profile_bookmarks_profile_id_bookmarked_profile_id_key | UNIQUE | profile_id | forge.profile_bookmarks.profile_id |
| forge.profile_bookmarks | profile_bookmarks_profile_id_bookmarked_profile_id_key | UNIQUE | bookmarked_profile_id | forge.profile_bookmarks.bookmarked_profile_id |
| forge.profile_bookmarks | profile_bookmarks_profile_id_fkey | FOREIGN KEY | profile_id | forge.profiles.id |
| forge.profile_degrees | 49505_50268_10_not_null | CHECK |  |  |
| forge.profile_degrees | 49505_50268_11_not_null | CHECK |  |  |
| forge.profile_degrees | 49505_50268_1_not_null | CHECK |  |  |
| forge.profile_degrees | 49505_50268_2_not_null | CHECK |  |  |
| forge.profile_degrees | 49505_50268_3_not_null | CHECK |  |  |
| forge.profile_degrees | 49505_50268_8_not_null | CHECK |  |  |
| forge.profile_degrees | 49505_50268_9_not_null | CHECK |  |  |
| forge.profile_degrees | profile_degrees_pkey | PRIMARY KEY | id | forge.profile_degrees.id |
| forge.profile_degrees | profile_degrees_profile_id_fkey | FOREIGN KEY | profile_id | forge.profiles.id |
| forge.profile_degrees | profile_degrees_visibility_check | CHECK |  | forge.profile_degrees.visibility |
| forge.profile_field_templates | 49505_49981_10_not_null | CHECK |  |  |
| forge.profile_field_templates | 49505_49981_11_not_null | CHECK |  |  |
| forge.profile_field_templates | 49505_49981_1_not_null | CHECK |  |  |
| forge.profile_field_templates | 49505_49981_2_not_null | CHECK |  |  |
| forge.profile_field_templates | 49505_49981_3_not_null | CHECK |  |  |
| forge.profile_field_templates | 49505_49981_4_not_null | CHECK |  |  |
| forge.profile_field_templates | 49505_49981_5_not_null | CHECK |  |  |
| forge.profile_field_templates | 49505_49981_6_not_null | CHECK |  |  |
| forge.profile_field_templates | 49505_49981_7_not_null | CHECK |  |  |
| forge.profile_field_templates | 49505_49981_8_not_null | CHECK |  |  |
| forge.profile_field_templates | 49505_49981_9_not_null | CHECK |  |  |
| forge.profile_field_templates | profile_field_templates_pkey | PRIMARY KEY | id | forge.profile_field_templates.id |
| forge.profile_field_templates | profile_field_templates_tenant_id_field_key_key | UNIQUE | field_key | forge.profile_field_templates.tenant_id |
| forge.profile_field_templates | profile_field_templates_tenant_id_field_key_key | UNIQUE | tenant_id | forge.profile_field_templates.tenant_id |
| forge.profile_field_templates | profile_field_templates_tenant_id_field_key_key | UNIQUE | tenant_id | forge.profile_field_templates.field_key |
| forge.profile_field_templates | profile_field_templates_tenant_id_field_key_key | UNIQUE | field_key | forge.profile_field_templates.field_key |
| forge.profile_field_templates | profile_field_templates_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.profile_field_templates | profile_field_templates_type_check | CHECK |  | forge.profile_field_templates.field_type |
| forge.profile_views | 49505_50366_1_not_null | CHECK |  |  |
| forge.profile_views | 49505_50366_2_not_null | CHECK |  |  |
| forge.profile_views | 49505_50366_3_not_null | CHECK |  |  |
| forge.profile_views | 49505_50366_4_not_null | CHECK |  |  |
| forge.profile_views | 49505_50366_5_not_null | CHECK |  |  |
| forge.profile_views | profile_views_no_self | CHECK |  | forge.profile_views.viewed_profile_id |
| forge.profile_views | profile_views_no_self | CHECK |  | forge.profile_views.viewer_profile_id |
| forge.profile_views | profile_views_pkey | PRIMARY KEY | id | forge.profile_views.id |
| forge.profile_views | profile_views_viewed_profile_id_fkey | FOREIGN KEY | viewed_profile_id | forge.profiles.id |
| forge.profile_views | profile_views_viewer_profile_id_fkey | FOREIGN KEY | viewer_profile_id | forge.profiles.id |
| forge.profiles | 49505_49595_1_not_null | CHECK |  |  |
| forge.profiles | 49505_49595_2_not_null | CHECK |  |  |
| forge.profiles | 49505_49595_33_not_null | CHECK |  |  |
| forge.profiles | 49505_49595_34_not_null | CHECK |  |  |
| forge.profiles | 49505_49595_35_not_null | CHECK |  |  |
| forge.profiles | 49505_49595_36_not_null | CHECK |  |  |
| forge.profiles | 49505_49595_37_not_null | CHECK |  |  |
| forge.profiles | 49505_49595_38_not_null | CHECK |  |  |
| forge.profiles | 49505_49595_39_not_null | CHECK |  |  |
| forge.profiles | 49505_49595_3_not_null | CHECK |  |  |
| forge.profiles | 49505_49595_40_not_null | CHECK |  |  |
| forge.profiles | 49505_49595_41_not_null | CHECK |  |  |
| forge.profiles | 49505_49595_42_not_null | CHECK |  |  |
| forge.profiles | 49505_49595_43_not_null | CHECK |  |  |
| forge.profiles | 49505_49595_46_not_null | CHECK |  |  |
| forge.profiles | 49505_49595_47_not_null | CHECK |  |  |
| forge.profiles | 49505_49595_6_not_null | CHECK |  |  |
| forge.profiles | 49505_49595_7_not_null | CHECK |  |  |
| forge.profiles | profiles_default_tenant_id_fkey | FOREIGN KEY | default_tenant_id | forge.tenants.id |
| forge.profiles | profiles_default_tenant_matches | CHECK |  | forge.profiles.default_tenant_id |
| forge.profiles | profiles_default_tenant_matches | CHECK |  | forge.profiles.tenant_id |
| forge.profiles | profiles_email_lowercase | CHECK |  | forge.profiles.email |
| forge.profiles | profiles_id_fkey | FOREIGN KEY | id |  |
| forge.profiles | profiles_pkey | PRIMARY KEY | id | forge.profiles.id |
| forge.profiles | profiles_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.programs | 49505_51115_10_not_null | CHECK |  |  |
| forge.programs | 49505_51115_11_not_null | CHECK |  |  |
| forge.programs | 49505_51115_1_not_null | CHECK |  |  |
| forge.programs | 49505_51115_2_not_null | CHECK |  |  |
| forge.programs | 49505_51115_3_not_null | CHECK |  |  |
| forge.programs | 49505_51115_5_not_null | CHECK |  |  |
| forge.programs | 49505_51115_6_not_null | CHECK |  |  |
| forge.programs | programs_created_by_fkey | FOREIGN KEY | created_by | forge.profiles.id |
| forge.programs | programs_pkey | PRIMARY KEY | id | forge.programs.id |
| forge.programs | programs_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.push_tokens | 49505_52040_10_not_null | CHECK |  |  |
| forge.push_tokens | 49505_52040_1_not_null | CHECK |  |  |
| forge.push_tokens | 49505_52040_2_not_null | CHECK |  |  |
| forge.push_tokens | 49505_52040_3_not_null | CHECK |  |  |
| forge.push_tokens | 49505_52040_4_not_null | CHECK |  |  |
| forge.push_tokens | 49505_52040_7_not_null | CHECK |  |  |
| forge.push_tokens | 49505_52040_9_not_null | CHECK |  |  |
| forge.push_tokens | push_tokens_pkey | PRIMARY KEY | id | forge.push_tokens.id |
| forge.push_tokens | push_tokens_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.push_tokens | push_tokens_user_id_fkey | FOREIGN KEY | user_id | forge.profiles.id |
| forge.push_tokens | push_tokens_user_id_token_key | UNIQUE | token | forge.push_tokens.token |
| forge.push_tokens | push_tokens_user_id_token_key | UNIQUE | user_id | forge.push_tokens.token |
| forge.push_tokens | push_tokens_user_id_token_key | UNIQUE | user_id | forge.push_tokens.user_id |
| forge.push_tokens | push_tokens_user_id_token_key | UNIQUE | token | forge.push_tokens.user_id |
| forge.rate_limits | 49505_50179_10_not_null | CHECK |  |  |
| forge.rate_limits | 49505_50179_1_not_null | CHECK |  |  |
| forge.rate_limits | 49505_50179_3_not_null | CHECK |  |  |
| forge.rate_limits | 49505_50179_4_not_null | CHECK |  |  |
| forge.rate_limits | 49505_50179_5_not_null | CHECK |  |  |
| forge.rate_limits | 49505_50179_6_not_null | CHECK |  |  |
| forge.rate_limits | 49505_50179_7_not_null | CHECK |  |  |
| forge.rate_limits | 49505_50179_8_not_null | CHECK |  |  |
| forge.rate_limits | 49505_50179_9_not_null | CHECK |  |  |
| forge.rate_limits | rate_limits_pkey | PRIMARY KEY | id | forge.rate_limits.id |
| forge.rate_limits | rate_limits_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.rate_limits | rate_limits_user_id_action_code_window_start_key | UNIQUE | window_start | forge.rate_limits.action_code |
| forge.rate_limits | rate_limits_user_id_action_code_window_start_key | UNIQUE | user_id | forge.rate_limits.user_id |
| forge.rate_limits | rate_limits_user_id_action_code_window_start_key | UNIQUE | action_code | forge.rate_limits.user_id |
| forge.rate_limits | rate_limits_user_id_action_code_window_start_key | UNIQUE | window_start | forge.rate_limits.user_id |
| forge.rate_limits | rate_limits_user_id_action_code_window_start_key | UNIQUE | user_id | forge.rate_limits.window_start |
| forge.rate_limits | rate_limits_user_id_action_code_window_start_key | UNIQUE | action_code | forge.rate_limits.window_start |
| forge.rate_limits | rate_limits_user_id_action_code_window_start_key | UNIQUE | window_start | forge.rate_limits.window_start |
| forge.rate_limits | rate_limits_user_id_action_code_window_start_key | UNIQUE | user_id | forge.rate_limits.action_code |
| forge.rate_limits | rate_limits_user_id_action_code_window_start_key | UNIQUE | action_code | forge.rate_limits.action_code |
| forge.rate_limits | rate_limits_user_id_fkey | FOREIGN KEY | user_id | forge.profiles.id |
| forge.resume_profiles | 49505_50387_10_not_null | CHECK |  |  |
| forge.resume_profiles | 49505_50387_1_not_null | CHECK |  |  |
| forge.resume_profiles | 49505_50387_2_not_null | CHECK |  |  |
| forge.resume_profiles | 49505_50387_3_not_null | CHECK |  |  |
| forge.resume_profiles | 49505_50387_5_not_null | CHECK |  |  |
| forge.resume_profiles | 49505_50387_6_not_null | CHECK |  |  |
| forge.resume_profiles | 49505_50387_7_not_null | CHECK |  |  |
| forge.resume_profiles | 49505_50387_8_not_null | CHECK |  |  |
| forge.resume_profiles | 49505_50387_9_not_null | CHECK |  |  |
| forge.resume_profiles | resume_profiles_pkey | PRIMARY KEY | id | forge.resume_profiles.id |
| forge.resume_profiles | resume_profiles_resume_id_fkey | FOREIGN KEY | resume_id | forge.user_resumes.id |
| forge.resume_profiles | resume_profiles_user_id_fkey | FOREIGN KEY | user_id | forge.profiles.id |
| forge.resume_profiles | resume_profiles_visibility_check | CHECK |  | forge.resume_profiles.visibility |
| forge.role_catalog | 49505_49698_10_not_null | CHECK |  |  |
| forge.role_catalog | 49505_49698_11_not_null | CHECK |  |  |
| forge.role_catalog | 49505_49698_1_not_null | CHECK |  |  |
| forge.role_catalog | 49505_49698_2_not_null | CHECK |  |  |
| forge.role_catalog | 49505_49698_3_not_null | CHECK |  |  |
| forge.role_catalog | 49505_49698_5_not_null | CHECK |  |  |
| forge.role_catalog | 49505_49698_6_not_null | CHECK |  |  |
| forge.role_catalog | 49505_49698_7_not_null | CHECK |  |  |
| forge.role_catalog | 49505_49698_8_not_null | CHECK |  |  |
| forge.role_catalog | 49505_49698_9_not_null | CHECK |  |  |
| forge.role_catalog | role_catalog_name_key | UNIQUE | name | forge.role_catalog.name |
| forge.role_catalog | role_catalog_pkey | PRIMARY KEY | id | forge.role_catalog.id |
| forge.role_permissions | 49505_49726_1_not_null | CHECK |  |  |
| forge.role_permissions | 49505_49726_2_not_null | CHECK |  |  |
| forge.role_permissions | 49505_49726_3_not_null | CHECK |  |  |
| forge.role_permissions | 49505_49726_4_not_null | CHECK |  |  |
| forge.role_permissions | role_permissions_permission_id_fkey | FOREIGN KEY | permission_id | forge.permission_catalog.id |
| forge.role_permissions | role_permissions_pkey | PRIMARY KEY | id | forge.role_permissions.id |
| forge.role_permissions | role_permissions_role_id_fkey | FOREIGN KEY | role_id | forge.role_catalog.id |
| forge.role_permissions | role_permissions_role_id_permission_id_key | UNIQUE | permission_id | forge.role_permissions.permission_id |
| forge.role_permissions | role_permissions_role_id_permission_id_key | UNIQUE | role_id | forge.role_permissions.role_id |
| forge.role_permissions | role_permissions_role_id_permission_id_key | UNIQUE | role_id | forge.role_permissions.permission_id |
| forge.role_permissions | role_permissions_role_id_permission_id_key | UNIQUE | permission_id | forge.role_permissions.role_id |
| forge.social_links | 49505_50324_1_not_null | CHECK |  |  |
| forge.social_links | 49505_50324_2_not_null | CHECK |  |  |
| forge.social_links | 49505_50324_3_not_null | CHECK |  |  |
| forge.social_links | 49505_50324_4_not_null | CHECK |  |  |
| forge.social_links | 49505_50324_5_not_null | CHECK |  |  |
| forge.social_links | 49505_50324_6_not_null | CHECK |  |  |
| forge.social_links | 49505_50324_7_not_null | CHECK |  |  |
| forge.social_links | social_links_pkey | PRIMARY KEY | id | forge.social_links.id |
| forge.social_links | social_links_platform_check | CHECK |  | forge.social_links.platform |
| forge.social_links | social_links_profile_id_fkey | FOREIGN KEY | profile_id | forge.profiles.id |
| forge.social_links | social_links_visibility_check | CHECK |  | forge.social_links.visibility |
| forge.student_placement_profiles | 49505_50887_10_not_null | CHECK |  |  |
| forge.student_placement_profiles | 49505_50887_11_not_null | CHECK |  |  |
| forge.student_placement_profiles | 49505_50887_1_not_null | CHECK |  |  |
| forge.student_placement_profiles | 49505_50887_2_not_null | CHECK |  |  |
| forge.student_placement_profiles | 49505_50887_3_not_null | CHECK |  |  |
| forge.student_placement_profiles | 49505_50887_9_not_null | CHECK |  |  |
| forge.student_placement_profiles | student_placement_profiles_pkey | PRIMARY KEY | id | forge.student_placement_profiles.id |
| forge.student_placement_profiles | student_placement_profiles_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.student_placement_profiles | student_placement_profiles_tenant_id_user_id_key | UNIQUE | tenant_id | forge.student_placement_profiles.user_id |
| forge.student_placement_profiles | student_placement_profiles_tenant_id_user_id_key | UNIQUE | user_id | forge.student_placement_profiles.user_id |
| forge.student_placement_profiles | student_placement_profiles_tenant_id_user_id_key | UNIQUE | tenant_id | forge.student_placement_profiles.tenant_id |
| forge.student_placement_profiles | student_placement_profiles_tenant_id_user_id_key | UNIQUE | user_id | forge.student_placement_profiles.tenant_id |
| forge.student_placement_profiles | student_placement_profiles_user_id_fkey | FOREIGN KEY | user_id | forge.profiles.id |
| forge.sub_processors | 49505_52411_1_not_null | CHECK |  |  |
| forge.sub_processors | 49505_52411_2_not_null | CHECK |  |  |
| forge.sub_processors | 49505_52411_3_not_null | CHECK |  |  |
| forge.sub_processors | 49505_52411_6_not_null | CHECK |  |  |
| forge.sub_processors | 49505_52411_7_not_null | CHECK |  |  |
| forge.sub_processors | 49505_52411_8_not_null | CHECK |  |  |
| forge.sub_processors | sub_processors_pkey | PRIMARY KEY | id | forge.sub_processors.id |
| forge.support_access_sessions | 49505_49903_10_not_null | CHECK |  |  |
| forge.support_access_sessions | 49505_49903_1_not_null | CHECK |  |  |
| forge.support_access_sessions | 49505_49903_2_not_null | CHECK |  |  |
| forge.support_access_sessions | 49505_49903_3_not_null | CHECK |  |  |
| forge.support_access_sessions | 49505_49903_5_not_null | CHECK |  |  |
| forge.support_access_sessions | 49505_49903_6_not_null | CHECK |  |  |
| forge.support_access_sessions | 49505_49903_7_not_null | CHECK |  |  |
| forge.support_access_sessions | support_access_sessions_approved_by_fkey | FOREIGN KEY | approved_by | forge.profiles.id |
| forge.support_access_sessions | support_access_sessions_pkey | PRIMARY KEY | id | forge.support_access_sessions.id |
| forge.support_access_sessions | support_access_sessions_requested_by_fkey | FOREIGN KEY | requested_by | forge.profiles.id |
| forge.support_access_sessions | support_access_sessions_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.support_access_sessions | support_session_expiry_valid | CHECK |  | forge.support_access_sessions.expires_at |
| forge.support_access_sessions | support_session_expiry_valid | CHECK |  | forge.support_access_sessions.starts_at |
| forge.support_ticket_messages | 49505_52539_1_not_null | CHECK |  |  |
| forge.support_ticket_messages | 49505_52539_2_not_null | CHECK |  |  |
| forge.support_ticket_messages | 49505_52539_3_not_null | CHECK |  |  |
| forge.support_ticket_messages | 49505_52539_4_not_null | CHECK |  |  |
| forge.support_ticket_messages | 49505_52539_5_not_null | CHECK |  |  |
| forge.support_ticket_messages | 49505_52539_6_not_null | CHECK |  |  |
| forge.support_ticket_messages | 49505_52539_7_not_null | CHECK |  |  |
| forge.support_ticket_messages | support_ticket_messages_author_id_fkey | FOREIGN KEY | author_id | forge.profiles.id |
| forge.support_ticket_messages | support_ticket_messages_pkey | PRIMARY KEY | id | forge.support_ticket_messages.id |
| forge.support_ticket_messages | support_ticket_messages_support_ticket_id_fkey | FOREIGN KEY | support_ticket_id | forge.support_tickets.id |
| forge.support_tickets | 49505_52507_13_not_null | CHECK |  |  |
| forge.support_tickets | 49505_52507_14_not_null | CHECK |  |  |
| forge.support_tickets | 49505_52507_1_not_null | CHECK |  |  |
| forge.support_tickets | 49505_52507_2_not_null | CHECK |  |  |
| forge.support_tickets | 49505_52507_3_not_null | CHECK |  |  |
| forge.support_tickets | 49505_52507_5_not_null | CHECK |  |  |
| forge.support_tickets | 49505_52507_6_not_null | CHECK |  |  |
| forge.support_tickets | 49505_52507_7_not_null | CHECK |  |  |
| forge.support_tickets | support_tickets_assignee_id_fkey | FOREIGN KEY | assignee_id | forge.profiles.id |
| forge.support_tickets | support_tickets_pkey | PRIMARY KEY | id | forge.support_tickets.id |
| forge.support_tickets | support_tickets_requester_id_fkey | FOREIGN KEY | requester_id | forge.profiles.id |
| forge.support_tickets | support_tickets_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.template_approvals | 49505_52335_1_not_null | CHECK |  |  |
| forge.template_approvals | 49505_52335_2_not_null | CHECK |  |  |
| forge.template_approvals | 49505_52335_5_not_null | CHECK |  |  |
| forge.template_approvals | 49505_52335_7_not_null | CHECK |  |  |
| forge.template_approvals | 49505_52335_8_not_null | CHECK |  |  |
| forge.template_approvals | template_approvals_approved_by_fkey | FOREIGN KEY | approved_by | forge.profiles.id |
| forge.template_approvals | template_approvals_pkey | PRIMARY KEY | id | forge.template_approvals.id |
| forge.template_approvals | template_approvals_requested_by_fkey | FOREIGN KEY | requested_by | forge.profiles.id |
| forge.template_approvals | template_approvals_template_pack_id_fkey | FOREIGN KEY | template_pack_id | forge.template_packs.id |
| forge.template_pack_items | 49505_52311_1_not_null | CHECK |  |  |
| forge.template_pack_items | 49505_52311_2_not_null | CHECK |  |  |
| forge.template_pack_items | 49505_52311_3_not_null | CHECK |  |  |
| forge.template_pack_items | 49505_52311_4_not_null | CHECK |  |  |
| forge.template_pack_items | 49505_52311_5_not_null | CHECK |  |  |
| forge.template_pack_items | 49505_52311_6_not_null | CHECK |  |  |
| forge.template_pack_items | 49505_52311_7_not_null | CHECK |  |  |
| forge.template_pack_items | template_pack_items_module_template_id_fkey | FOREIGN KEY | module_template_id | forge.module_templates.id |
| forge.template_pack_items | template_pack_items_pkey | PRIMARY KEY | id | forge.template_pack_items.id |
| forge.template_pack_items | template_pack_items_template_pack_id_fkey | FOREIGN KEY | template_pack_id | forge.template_packs.id |
| forge.template_pack_items | template_pack_items_template_pack_id_module_template_id_key | UNIQUE | template_pack_id | forge.template_pack_items.template_pack_id |
| forge.template_pack_items | template_pack_items_template_pack_id_module_template_id_key | UNIQUE | template_pack_id | forge.template_pack_items.module_template_id |
| forge.template_pack_items | template_pack_items_template_pack_id_module_template_id_key | UNIQUE | module_template_id | forge.template_pack_items.module_template_id |
| forge.template_pack_items | template_pack_items_template_pack_id_module_template_id_key | UNIQUE | module_template_id | forge.template_pack_items.template_pack_id |
| forge.template_packs | 49505_52297_1_not_null | CHECK |  |  |
| forge.template_packs | 49505_52297_2_not_null | CHECK |  |  |
| forge.template_packs | 49505_52297_3_not_null | CHECK |  |  |
| forge.template_packs | 49505_52297_5_not_null | CHECK |  |  |
| forge.template_packs | 49505_52297_6_not_null | CHECK |  |  |
| forge.template_packs | 49505_52297_7_not_null | CHECK |  |  |
| forge.template_packs | 49505_52297_8_not_null | CHECK |  |  |
| forge.template_packs | template_packs_code_key | UNIQUE | code | forge.template_packs.code |
| forge.template_packs | template_packs_pkey | PRIMARY KEY | id | forge.template_packs.id |
| forge.tenant_customizations | 49505_52436_1_not_null | CHECK |  |  |
| forge.tenant_customizations | 49505_52436_2_not_null | CHECK |  |  |
| forge.tenant_customizations | 49505_52436_3_not_null | CHECK |  |  |
| forge.tenant_customizations | 49505_52436_4_not_null | CHECK |  |  |
| forge.tenant_customizations | 49505_52436_5_not_null | CHECK |  |  |
| forge.tenant_customizations | 49505_52436_6_not_null | CHECK |  |  |
| forge.tenant_customizations | 49505_52436_8_not_null | CHECK |  |  |
| forge.tenant_customizations | 49505_52436_9_not_null | CHECK |  |  |
| forge.tenant_customizations | tenant_customizations_created_by_fkey | FOREIGN KEY | created_by | forge.profiles.id |
| forge.tenant_customizations | tenant_customizations_pkey | PRIMARY KEY | id | forge.tenant_customizations.id |
| forge.tenant_customizations | tenant_customizations_tenant_id_catalog_table_catalog_recor_key | UNIQUE | catalog_record_id | forge.tenant_customizations.catalog_table |
| forge.tenant_customizations | tenant_customizations_tenant_id_catalog_table_catalog_recor_key | UNIQUE | tenant_id | forge.tenant_customizations.catalog_record_id |
| forge.tenant_customizations | tenant_customizations_tenant_id_catalog_table_catalog_recor_key | UNIQUE | catalog_table | forge.tenant_customizations.catalog_record_id |
| forge.tenant_customizations | tenant_customizations_tenant_id_catalog_table_catalog_recor_key | UNIQUE | catalog_record_id | forge.tenant_customizations.catalog_record_id |
| forge.tenant_customizations | tenant_customizations_tenant_id_catalog_table_catalog_recor_key | UNIQUE | catalog_record_id | forge.tenant_customizations.tenant_id |
| forge.tenant_customizations | tenant_customizations_tenant_id_catalog_table_catalog_recor_key | UNIQUE | catalog_table | forge.tenant_customizations.tenant_id |
| forge.tenant_customizations | tenant_customizations_tenant_id_catalog_table_catalog_recor_key | UNIQUE | tenant_id | forge.tenant_customizations.tenant_id |
| forge.tenant_customizations | tenant_customizations_tenant_id_catalog_table_catalog_recor_key | UNIQUE | catalog_table | forge.tenant_customizations.catalog_table |
| forge.tenant_customizations | tenant_customizations_tenant_id_catalog_table_catalog_recor_key | UNIQUE | tenant_id | forge.tenant_customizations.catalog_table |
| forge.tenant_customizations | tenant_customizations_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.tenant_entitlements | 49505_49810_1_not_null | CHECK |  |  |
| forge.tenant_entitlements | 49505_49810_2_not_null | CHECK |  |  |
| forge.tenant_entitlements | 49505_49810_4_not_null | CHECK |  |  |
| forge.tenant_entitlements | 49505_49810_5_not_null | CHECK |  |  |
| forge.tenant_entitlements | 49505_49810_9_not_null | CHECK |  |  |
| forge.tenant_entitlements | tenant_entitlements_configured_by_fkey | FOREIGN KEY | configured_by | forge.profiles.id |
| forge.tenant_entitlements | tenant_entitlements_package_id_fkey | FOREIGN KEY | package_id | forge.packages.id |
| forge.tenant_entitlements | tenant_entitlements_pkey | PRIMARY KEY | id | forge.tenant_entitlements.id |
| forge.tenant_entitlements | tenant_entitlements_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.tenant_entitlements | tenant_entitlements_tenant_id_package_id_key | UNIQUE | tenant_id | forge.tenant_entitlements.package_id |
| forge.tenant_entitlements | tenant_entitlements_tenant_id_package_id_key | UNIQUE | package_id | forge.tenant_entitlements.package_id |
| forge.tenant_entitlements | tenant_entitlements_tenant_id_package_id_key | UNIQUE | package_id | forge.tenant_entitlements.tenant_id |
| forge.tenant_entitlements | tenant_entitlements_tenant_id_package_id_key | UNIQUE | tenant_id | forge.tenant_entitlements.tenant_id |
| forge.tenant_memberships | 49505_49664_1_not_null | CHECK |  |  |
| forge.tenant_memberships | 49505_49664_2_not_null | CHECK |  |  |
| forge.tenant_memberships | 49505_49664_3_not_null | CHECK |  |  |
| forge.tenant_memberships | 49505_49664_4_not_null | CHECK |  |  |
| forge.tenant_memberships | 49505_49664_5_not_null | CHECK |  |  |
| forge.tenant_memberships | 49505_49664_6_not_null | CHECK |  |  |
| forge.tenant_memberships | 49505_49664_8_not_null | CHECK |  |  |
| forge.tenant_memberships | tenant_memberships_granted_by_fkey | FOREIGN KEY | granted_by | forge.profiles.id |
| forge.tenant_memberships | tenant_memberships_pkey | PRIMARY KEY | id | forge.tenant_memberships.id |
| forge.tenant_memberships | tenant_memberships_revoked_by_fkey | FOREIGN KEY | revoked_by | forge.profiles.id |
| forge.tenant_memberships | tenant_memberships_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.tenant_memberships | tenant_memberships_tenant_id_user_id_tenant_role_key | UNIQUE | tenant_id | forge.tenant_memberships.user_id |
| forge.tenant_memberships | tenant_memberships_tenant_id_user_id_tenant_role_key | UNIQUE | user_id | forge.tenant_memberships.user_id |
| forge.tenant_memberships | tenant_memberships_tenant_id_user_id_tenant_role_key | UNIQUE | tenant_role | forge.tenant_memberships.user_id |
| forge.tenant_memberships | tenant_memberships_tenant_id_user_id_tenant_role_key | UNIQUE | tenant_id | forge.tenant_memberships.tenant_role |
| forge.tenant_memberships | tenant_memberships_tenant_id_user_id_tenant_role_key | UNIQUE | user_id | forge.tenant_memberships.tenant_role |
| forge.tenant_memberships | tenant_memberships_tenant_id_user_id_tenant_role_key | UNIQUE | tenant_role | forge.tenant_memberships.tenant_role |
| forge.tenant_memberships | tenant_memberships_tenant_id_user_id_tenant_role_key | UNIQUE | tenant_id | forge.tenant_memberships.tenant_id |
| forge.tenant_memberships | tenant_memberships_tenant_id_user_id_tenant_role_key | UNIQUE | user_id | forge.tenant_memberships.tenant_id |
| forge.tenant_memberships | tenant_memberships_tenant_id_user_id_tenant_role_key | UNIQUE | tenant_role | forge.tenant_memberships.tenant_id |
| forge.tenant_memberships | tenant_memberships_user_id_fkey | FOREIGN KEY | user_id | forge.profiles.id |
| forge.tenant_module_entitlements | 49505_49851_1_not_null | CHECK |  |  |
| forge.tenant_module_entitlements | 49505_49851_2_not_null | CHECK |  |  |
| forge.tenant_module_entitlements | 49505_49851_3_not_null | CHECK |  |  |
| forge.tenant_module_entitlements | 49505_49851_4_not_null | CHECK |  |  |
| forge.tenant_module_entitlements | 49505_49851_5_not_null | CHECK |  |  |
| forge.tenant_module_entitlements | 49505_49851_7_not_null | CHECK |  |  |
| forge.tenant_module_entitlements | tenant_module_entitlements_configured_by_fkey | FOREIGN KEY | configured_by | forge.profiles.id |
| forge.tenant_module_entitlements | tenant_module_entitlements_module_key_fkey | FOREIGN KEY | module_key | forge.module_catalog.module_key |
| forge.tenant_module_entitlements | tenant_module_entitlements_pkey | PRIMARY KEY | id | forge.tenant_module_entitlements.id |
| forge.tenant_module_entitlements | tenant_module_entitlements_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.tenant_module_entitlements | tenant_module_entitlements_tenant_id_module_key_key | UNIQUE | module_key | forge.tenant_module_entitlements.tenant_id |
| forge.tenant_module_entitlements | tenant_module_entitlements_tenant_id_module_key_key | UNIQUE | tenant_id | forge.tenant_module_entitlements.tenant_id |
| forge.tenant_module_entitlements | tenant_module_entitlements_tenant_id_module_key_key | UNIQUE | module_key | forge.tenant_module_entitlements.module_key |
| forge.tenant_module_entitlements | tenant_module_entitlements_tenant_id_module_key_key | UNIQUE | tenant_id | forge.tenant_module_entitlements.module_key |
| forge.tenants | 49505_49579_14_not_null | CHECK |  |  |
| forge.tenants | 49505_49579_15_not_null | CHECK |  |  |
| forge.tenants | 49505_49579_1_not_null | CHECK |  |  |
| forge.tenants | 49505_49579_2_not_null | CHECK |  |  |
| forge.tenants | 49505_49579_3_not_null | CHECK |  |  |
| forge.tenants | 49505_49579_4_not_null | CHECK |  |  |
| forge.tenants | 49505_49579_5_not_null | CHECK |  |  |
| forge.tenants | 49505_49579_8_not_null | CHECK |  |  |
| forge.tenants | tenants_pkey | PRIMARY KEY | id | forge.tenants.id |
| forge.tenants | tenants_retirement_requires_approval | CHECK |  | forge.tenants.retirement_approved_by |
| forge.tenants | tenants_retirement_requires_approval | CHECK |  | forge.tenants.status |
| forge.tenants | tenants_slug_format | CHECK |  | forge.tenants.slug |
| forge.tenants | tenants_slug_key | UNIQUE | slug | forge.tenants.slug |
| forge.user_consents | 49505_50119_1_not_null | CHECK |  |  |
| forge.user_consents | 49505_50119_2_not_null | CHECK |  |  |
| forge.user_consents | 49505_50119_3_not_null | CHECK |  |  |
| forge.user_consents | 49505_50119_4_not_null | CHECK |  |  |
| forge.user_consents | 49505_50119_5_not_null | CHECK |  |  |
| forge.user_consents | 49505_50119_9_not_null | CHECK |  |  |
| forge.user_consents | user_consents_pkey | PRIMARY KEY | id | forge.user_consents.id |
| forge.user_consents | user_consents_tenant_id_fkey | FOREIGN KEY | tenant_id | forge.tenants.id |
| forge.user_consents | user_consents_tenant_id_user_id_consent_type_key | UNIQUE | tenant_id | forge.user_consents.tenant_id |
| forge.user_consents | user_consents_tenant_id_user_id_consent_type_key | UNIQUE | consent_type | forge.user_consents.user_id |
| forge.user_consents | user_consents_tenant_id_user_id_consent_type_key | UNIQUE | user_id | forge.user_consents.tenant_id |
| forge.user_consents | user_consents_tenant_id_user_id_consent_type_key | UNIQUE | consent_type | forge.user_consents.tenant_id |
| forge.user_consents | user_consents_tenant_id_user_id_consent_type_key | UNIQUE | tenant_id | forge.user_consents.consent_type |
| forge.user_consents | user_consents_tenant_id_user_id_consent_type_key | UNIQUE | user_id | forge.user_consents.consent_type |
| forge.user_consents | user_consents_tenant_id_user_id_consent_type_key | UNIQUE | consent_type | forge.user_consents.consent_type |
| forge.user_consents | user_consents_tenant_id_user_id_consent_type_key | UNIQUE | tenant_id | forge.user_consents.user_id |
| forge.user_consents | user_consents_tenant_id_user_id_consent_type_key | UNIQUE | user_id | forge.user_consents.user_id |
| forge.user_consents | user_consents_user_id_fkey | FOREIGN KEY | user_id | forge.profiles.id |
| forge.user_resumes | 49505_50287_1_not_null | CHECK |  |  |
| forge.user_resumes | 49505_50287_2_not_null | CHECK |  |  |
| forge.user_resumes | 49505_50287_6_not_null | CHECK |  |  |
| forge.user_resumes | 49505_50287_7_not_null | CHECK |  |  |
| forge.user_resumes | 49505_50287_8_not_null | CHECK |  |  |
| forge.user_resumes | 49505_50287_9_not_null | CHECK |  |  |
| forge.user_resumes | user_resumes_pkey | PRIMARY KEY | id | forge.user_resumes.id |
| forge.user_resumes | user_resumes_user_id_fkey | FOREIGN KEY | user_id | forge.profiles.id |
| forge.user_resumes | user_resumes_visibility_check | CHECK |  | forge.user_resumes.visibility |
| public._migration_staging | 2200_20663_1_not_null | CHECK |  |  |
| public._migration_staging | _migration_staging_pkey | PRIMARY KEY | part | public._migration_staging.part |
| public.account_deletion_requests | 2200_20668_1_not_null | CHECK |  |  |
| public.account_deletion_requests | 2200_20668_2_not_null | CHECK |  |  |
| public.account_deletion_requests | 2200_20668_3_not_null | CHECK |  |  |
| public.account_deletion_requests | 2200_20668_7_not_null | CHECK |  |  |
| public.account_deletion_requests | account_deletion_requests_admin_id_fkey | FOREIGN KEY | admin_id | public.profiles.id |
| public.account_deletion_requests | account_deletion_requests_pkey | PRIMARY KEY | id | public.account_deletion_requests.id |
| public.account_deletion_requests | account_deletion_requests_status_check | CHECK |  | public.account_deletion_requests.status |
| public.account_deletion_requests | account_deletion_requests_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.achievements | 2200_20681_1_not_null | CHECK |  |  |
| public.achievements | 2200_20681_3_not_null | CHECK |  |  |
| public.achievements | achievements_achievement_type_check | CHECK |  | public.achievements.achievement_type |
| public.achievements | achievements_pkey | PRIMARY KEY | id | public.achievements.id |
| public.achievements | achievements_profile_id_fkey | FOREIGN KEY | profile_id | public.profiles.id |
| public.activity_events | 2200_20690_18_not_null | CHECK |  |  |
| public.activity_events | 2200_20690_1_not_null | CHECK |  |  |
| public.activity_events | 2200_20690_20_not_null | CHECK |  |  |
| public.activity_events | 2200_20690_21_not_null | CHECK |  |  |
| public.activity_events | 2200_20690_4_not_null | CHECK |  |  |
| public.activity_events | 2200_20690_5_not_null | CHECK |  |  |
| public.activity_events | 2200_20690_7_not_null | CHECK |  |  |
| public.activity_events | activity_events_actor_id_fkey | FOREIGN KEY | actor_id | public.profiles.id |
| public.activity_events | activity_events_idempotency_key_key | UNIQUE | idempotency_key | public.activity_events.idempotency_key |
| public.activity_events | activity_events_pkey | PRIMARY KEY | id | public.activity_events.id |
| public.activity_log | 2200_20701_1_not_null | CHECK |  |  |
| public.activity_log | 2200_20701_2_not_null | CHECK |  |  |
| public.activity_log | 2200_20701_3_not_null | CHECK |  |  |
| public.activity_log | 2200_20701_5_not_null | CHECK |  |  |
| public.activity_log | 2200_20701_7_not_null | CHECK |  |  |
| public.activity_log | activity_log_pkey | PRIMARY KEY | id | public.activity_log.id |
| public.activity_logs | 2200_20710_1_not_null | CHECK |  |  |
| public.activity_logs | 2200_20710_3_not_null | CHECK |  |  |
| public.activity_logs | 2200_20710_4_not_null | CHECK |  |  |
| public.activity_logs | 2200_20710_5_not_null | CHECK |  |  |
| public.activity_logs | 2200_20710_8_not_null | CHECK |  |  |
| public.activity_logs | activity_logs_pkey | PRIMARY KEY | id | public.activity_logs.id |
| public.activity_logs | activity_logs_profile_id_fkey | FOREIGN KEY | profile_id | public.profiles.id |
| public.admin_actions | 2200_20718_10_not_null | CHECK |  |  |
| public.admin_actions | 2200_20718_1_not_null | CHECK |  |  |
| public.admin_actions | 2200_20718_3_not_null | CHECK |  |  |
| public.admin_actions | 2200_20718_4_not_null | CHECK |  |  |
| public.admin_actions | 2200_20718_9_not_null | CHECK |  |  |
| public.admin_actions | admin_actions_admin_fk | FOREIGN KEY | admin_id | public.profiles.id |
| public.admin_actions | admin_actions_admin_id_fkey | FOREIGN KEY | admin_id | public.profiles.id |
| public.admin_actions | admin_actions_pkey | PRIMARY KEY | id | public.admin_actions.id |
| public.admin_analytics_audit_log | 2200_20728_1_not_null | CHECK |  |  |
| public.admin_analytics_audit_log | 2200_20728_2_not_null | CHECK |  |  |
| public.admin_analytics_audit_log | 2200_20728_3_not_null | CHECK |  |  |
| public.admin_analytics_audit_log | 2200_20728_4_not_null | CHECK |  |  |
| public.admin_analytics_audit_log | 2200_20728_5_not_null | CHECK |  |  |
| public.admin_analytics_audit_log | 2200_20728_6_not_null | CHECK |  |  |
| public.admin_analytics_audit_log | 2200_20728_7_not_null | CHECK |  |  |
| public.admin_analytics_audit_log | admin_analytics_audit_log_admin_fk | FOREIGN KEY | admin_id | public.profiles.id |
| public.admin_analytics_audit_log | admin_analytics_audit_log_admin_id_fkey | FOREIGN KEY | admin_id | public.profiles.id |
| public.admin_analytics_audit_log | admin_analytics_audit_log_pkey | PRIMARY KEY | id | public.admin_analytics_audit_log.id |
| public.admin_deletion_audit_log | 2200_20742_1_not_null | CHECK |  |  |
| public.admin_deletion_audit_log | 2200_20742_2_not_null | CHECK |  |  |
| public.admin_deletion_audit_log | 2200_20742_3_not_null | CHECK |  |  |
| public.admin_deletion_audit_log | 2200_20742_4_not_null | CHECK |  |  |
| public.admin_deletion_audit_log | 2200_20742_7_not_null | CHECK |  |  |
| public.admin_deletion_audit_log | 2200_20742_8_not_null | CHECK |  |  |
| public.admin_deletion_audit_log | 2200_20742_9_not_null | CHECK |  |  |
| public.admin_deletion_audit_log | admin_deletion_audit_log_deletion_type_check | CHECK |  | public.admin_deletion_audit_log.deletion_type |
| public.admin_deletion_audit_log | admin_deletion_audit_log_pkey | PRIMARY KEY | id | public.admin_deletion_audit_log.id |
| public.admin_impersonation_sessions | 2200_20752_11_not_null | CHECK |  |  |
| public.admin_impersonation_sessions | 2200_20752_12_not_null | CHECK |  |  |
| public.admin_impersonation_sessions | 2200_20752_1_not_null | CHECK |  |  |
| public.admin_impersonation_sessions | 2200_20752_2_not_null | CHECK |  |  |
| public.admin_impersonation_sessions | 2200_20752_3_not_null | CHECK |  |  |
| public.admin_impersonation_sessions | admin_impersonation_sessions_admin_id_fkey | FOREIGN KEY | admin_id |  |
| public.admin_impersonation_sessions | admin_impersonation_sessions_pkey | PRIMARY KEY | id | public.admin_impersonation_sessions.id |
| public.admin_impersonation_sessions | admin_impersonation_sessions_session_token_key | UNIQUE | session_token | public.admin_impersonation_sessions.session_token |
| public.admin_impersonation_sessions | admin_impersonation_sessions_target_user_id_fkey | FOREIGN KEY | target_user_id |  |
| public.admin_invalid_degree_programs_audit | 2200_20764_1_not_null | CHECK |  |  |
| public.admin_invalid_degree_programs_audit | admin_invalid_degree_programs_audit_pkey | PRIMARY KEY | id | public.admin_invalid_degree_programs_audit.id |
| public.admin_narratives | 2200_20770_1_not_null | CHECK |  |  |
| public.admin_narratives | 2200_20770_7_not_null | CHECK |  |  |
| public.admin_narratives | admin_narratives_admin_id_fkey | FOREIGN KEY | admin_id | public.profiles.id |
| public.admin_narratives | admin_narratives_admin_id_key | UNIQUE | admin_id | public.admin_narratives.admin_id |
| public.admin_narratives | admin_narratives_pkey | PRIMARY KEY | id | public.admin_narratives.id |
| public.admin_notifications | 2200_20778_1_not_null | CHECK |  |  |
| public.admin_notifications | 2200_20778_2_not_null | CHECK |  |  |
| public.admin_notifications | 2200_20778_3_not_null | CHECK |  |  |
| public.admin_notifications | 2200_20778_4_not_null | CHECK |  |  |
| public.admin_notifications | 2200_20778_8_not_null | CHECK |  |  |
| public.admin_notifications | 2200_20778_9_not_null | CHECK |  |  |
| public.admin_notifications | admin_notifications_pkey | PRIMARY KEY | id | public.admin_notifications.id |
| public.admin_notifications | chk_admin_notifications_entity_type | CHECK |  | public.admin_notifications.entity_type |
| public.ai_rate_limit_windows | 2200_20799_1_not_null | CHECK |  |  |
| public.ai_rate_limit_windows | 2200_20799_2_not_null | CHECK |  |  |
| public.ai_rate_limit_windows | 2200_20799_3_not_null | CHECK |  |  |
| public.ai_rate_limit_windows | 2200_20799_4_not_null | CHECK |  |  |
| public.ai_rate_limit_windows | 2200_20799_5_not_null | CHECK |  |  |
| public.ai_rate_limit_windows | 2200_20799_6_not_null | CHECK |  |  |
| public.ai_rate_limit_windows | ai_rate_limit_windows_pkey | PRIMARY KEY | bucket_key | public.ai_rate_limit_windows.bucket_key |
| public.ai_usage_logs | 2200_20806_15_not_null | CHECK |  |  |
| public.ai_usage_logs | 2200_20806_1_not_null | CHECK |  |  |
| public.ai_usage_logs | 2200_20806_3_not_null | CHECK |  |  |
| public.ai_usage_logs | ai_usage_logs_pkey | PRIMARY KEY | id | public.ai_usage_logs.id |
| public.ai_usage_logs | ai_usage_logs_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.alert_transition_suggestions | 2200_20816_10_not_null | CHECK |  |  |
| public.alert_transition_suggestions | 2200_20816_11_not_null | CHECK |  |  |
| public.alert_transition_suggestions | 2200_20816_13_not_null | CHECK |  |  |
| public.alert_transition_suggestions | 2200_20816_1_not_null | CHECK |  |  |
| public.alert_transition_suggestions | 2200_20816_2_not_null | CHECK |  |  |
| public.alert_transition_suggestions | 2200_20816_3_not_null | CHECK |  |  |
| public.alert_transition_suggestions | 2200_20816_9_not_null | CHECK |  |  |
| public.alert_transition_suggestions | alert_transition_suggestions_alert_id_fkey | FOREIGN KEY | alert_id | public.job_alerts.id |
| public.alert_transition_suggestions | alert_transition_suggestions_pkey | PRIMARY KEY | id | public.alert_transition_suggestions.id |
| public.alert_transition_suggestions | alert_transition_suggestions_status_check | CHECK |  | public.alert_transition_suggestions.status |
| public.alert_transition_suggestions | alert_transition_suggestions_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.alert_transition_suggestions | one_pending_per_alert | UNIQUE | status | public.alert_transition_suggestions.status |
| public.alert_transition_suggestions | one_pending_per_alert | UNIQUE | alert_id | public.alert_transition_suggestions.alert_id |
| public.alert_transition_suggestions | one_pending_per_alert | UNIQUE | status | public.alert_transition_suggestions.alert_id |
| public.alert_transition_suggestions | one_pending_per_alert | UNIQUE | alert_id | public.alert_transition_suggestions.status |
| public.alumni_giving_audit_events | 2200_20832_11_not_null | CHECK |  |  |
| public.alumni_giving_audit_events | 2200_20832_12_not_null | CHECK |  |  |
| public.alumni_giving_audit_events | 2200_20832_1_not_null | CHECK |  |  |
| public.alumni_giving_audit_events | 2200_20832_4_not_null | CHECK |  |  |
| public.alumni_giving_audit_events | 2200_20832_6_not_null | CHECK |  |  |
| public.alumni_giving_audit_events | 2200_20832_7_not_null | CHECK |  |  |
| public.alumni_giving_audit_events | alumni_giving_audit_events_actor_id_fkey | FOREIGN KEY | actor_id | public.profiles.id |
| public.alumni_giving_audit_events | alumni_giving_audit_events_contribution_id_fkey | FOREIGN KEY | contribution_id | public.alumni_giving_contributions.id |
| public.alumni_giving_audit_events | alumni_giving_audit_events_giving_item_id_fkey | FOREIGN KEY | giving_item_id | public.alumni_giving_items.id |
| public.alumni_giving_audit_events | alumni_giving_audit_events_pkey | PRIMARY KEY | id | public.alumni_giving_audit_events.id |
| public.alumni_giving_contributions | 2200_19306_15_not_null | CHECK |  |  |
| public.alumni_giving_contributions | 2200_19306_16_not_null | CHECK |  |  |
| public.alumni_giving_contributions | 2200_19306_1_not_null | CHECK |  |  |
| public.alumni_giving_contributions | 2200_19306_2_not_null | CHECK |  |  |
| public.alumni_giving_contributions | 2200_19306_3_not_null | CHECK |  |  |
| public.alumni_giving_contributions | 2200_19306_4_not_null | CHECK |  |  |
| public.alumni_giving_contributions | 2200_19306_5_not_null | CHECK |  |  |
| public.alumni_giving_contributions | 2200_19306_6_not_null | CHECK |  |  |
| public.alumni_giving_contributions | 2200_19306_7_not_null | CHECK |  |  |
| public.alumni_giving_contributions | alumni_giving_contributions_amount_check | CHECK |  | public.alumni_giving_contributions.amount |
| public.alumni_giving_contributions | alumni_giving_contributions_contributor_id_fkey | FOREIGN KEY | contributor_id | public.profiles.id |
| public.alumni_giving_contributions | alumni_giving_contributions_giving_item_id_fkey | FOREIGN KEY | giving_item_id | public.alumni_giving_items.id |
| public.alumni_giving_contributions | alumni_giving_contributions_pkey | PRIMARY KEY | id | public.alumni_giving_contributions.id |
| public.alumni_giving_contributions | alumni_giving_contributions_verified_by_fkey | FOREIGN KEY | verified_by | public.profiles.id |
| public.alumni_giving_item_links | 2200_20840_1_not_null | CHECK |  |  |
| public.alumni_giving_item_links | 2200_20840_2_not_null | CHECK |  |  |
| public.alumni_giving_item_links | 2200_20840_3_not_null | CHECK |  |  |
| public.alumni_giving_item_links | 2200_20840_4_not_null | CHECK |  |  |
| public.alumni_giving_item_links | 2200_20840_5_not_null | CHECK |  |  |
| public.alumni_giving_item_links | 2200_20840_6_not_null | CHECK |  |  |
| public.alumni_giving_item_links | 2200_20840_7_not_null | CHECK |  |  |
| public.alumni_giving_item_links | alumni_giving_item_links_giving_item_id_fkey | FOREIGN KEY | giving_item_id | public.alumni_giving_items.id |
| public.alumni_giving_item_links | alumni_giving_item_links_giving_item_id_link_type_linked_en_key | UNIQUE | giving_item_id | public.alumni_giving_item_links.linked_entity_id |
| public.alumni_giving_item_links | alumni_giving_item_links_giving_item_id_link_type_linked_en_key | UNIQUE | linked_entity_id | public.alumni_giving_item_links.link_type |
| public.alumni_giving_item_links | alumni_giving_item_links_giving_item_id_link_type_linked_en_key | UNIQUE | link_type | public.alumni_giving_item_links.link_type |
| public.alumni_giving_item_links | alumni_giving_item_links_giving_item_id_link_type_linked_en_key | UNIQUE | giving_item_id | public.alumni_giving_item_links.link_type |
| public.alumni_giving_item_links | alumni_giving_item_links_giving_item_id_link_type_linked_en_key | UNIQUE | linked_entity_id | public.alumni_giving_item_links.giving_item_id |
| public.alumni_giving_item_links | alumni_giving_item_links_giving_item_id_link_type_linked_en_key | UNIQUE | link_type | public.alumni_giving_item_links.giving_item_id |
| public.alumni_giving_item_links | alumni_giving_item_links_giving_item_id_link_type_linked_en_key | UNIQUE | giving_item_id | public.alumni_giving_item_links.giving_item_id |
| public.alumni_giving_item_links | alumni_giving_item_links_giving_item_id_link_type_linked_en_key | UNIQUE | linked_entity_id | public.alumni_giving_item_links.linked_entity_id |
| public.alumni_giving_item_links | alumni_giving_item_links_giving_item_id_link_type_linked_en_key | UNIQUE | link_type | public.alumni_giving_item_links.linked_entity_id |
| public.alumni_giving_item_links | alumni_giving_item_links_pkey | PRIMARY KEY | id | public.alumni_giving_item_links.id |
| public.alumni_giving_items | 2200_19351_10_not_null | CHECK |  |  |
| public.alumni_giving_items | 2200_19351_11_not_null | CHECK |  |  |
| public.alumni_giving_items | 2200_19351_13_not_null | CHECK |  |  |
| public.alumni_giving_items | 2200_19351_14_not_null | CHECK |  |  |
| public.alumni_giving_items | 2200_19351_15_not_null | CHECK |  |  |
| public.alumni_giving_items | 2200_19351_17_not_null | CHECK |  |  |
| public.alumni_giving_items | 2200_19351_1_not_null | CHECK |  |  |
| public.alumni_giving_items | 2200_19351_20_not_null | CHECK |  |  |
| public.alumni_giving_items | 2200_19351_24_not_null | CHECK |  |  |
| public.alumni_giving_items | 2200_19351_25_not_null | CHECK |  |  |
| public.alumni_giving_items | 2200_19351_28_not_null | CHECK |  |  |
| public.alumni_giving_items | 2200_19351_2_not_null | CHECK |  |  |
| public.alumni_giving_items | 2200_19351_4_not_null | CHECK |  |  |
| public.alumni_giving_items | 2200_19351_6_not_null | CHECK |  |  |
| public.alumni_giving_items | 2200_19351_7_not_null | CHECK |  |  |
| public.alumni_giving_items | alumni_giving_items_created_by_fkey | FOREIGN KEY | created_by | public.profiles.id |
| public.alumni_giving_items | alumni_giving_items_goal_amount_check | CHECK |  | public.alumni_giving_items.goal_amount |
| public.alumni_giving_items | alumni_giving_items_pkey | PRIMARY KEY | id | public.alumni_giving_items.id |
| public.alumni_giving_items | alumni_giving_items_reviewed_by_fkey | FOREIGN KEY | reviewed_by | public.profiles.id |
| public.alumni_referrals | 2200_20849_10_not_null | CHECK |  |  |
| public.alumni_referrals | 2200_20849_1_not_null | CHECK |  |  |
| public.alumni_referrals | 2200_20849_2_not_null | CHECK |  |  |
| public.alumni_referrals | 2200_20849_3_not_null | CHECK |  |  |
| public.alumni_referrals | 2200_20849_9_not_null | CHECK |  |  |
| public.alumni_referrals | alumni_referrals_applicant_id_fkey | FOREIGN KEY | applicant_id | public.profiles.id |
| public.alumni_referrals | alumni_referrals_job_application_id_fkey | FOREIGN KEY | job_application_id | public.job_applications.id |
| public.alumni_referrals | alumni_referrals_job_id_fkey | FOREIGN KEY | job_id | public.jobs.id |
| public.alumni_referrals | alumni_referrals_outcome_status_check | CHECK |  | public.alumni_referrals.outcome_status |
| public.alumni_referrals | alumni_referrals_pkey | PRIMARY KEY | id | public.alumni_referrals.id |
| public.alumni_referrals | alumni_referrals_shared_by_profile_id_fkey | FOREIGN KEY | shared_by_profile_id | public.profiles.id |
| public.api_versions | 2200_20859_1_not_null | CHECK |  |  |
| public.api_versions | 2200_20859_2_not_null | CHECK |  |  |
| public.api_versions | 2200_20859_3_not_null | CHECK |  |  |
| public.api_versions | 2200_20859_4_not_null | CHECK |  |  |
| public.api_versions | 2200_20859_8_not_null | CHECK |  |  |
| public.api_versions | api_versions_pkey | PRIMARY KEY | id | public.api_versions.id |
| public.api_versions | api_versions_status_check | CHECK |  | public.api_versions.status |
| public.api_versions | api_versions_version_key | UNIQUE | version | public.api_versions.version |
| public.application_insights | 2200_20869_1_not_null | CHECK |  |  |
| public.application_insights | 2200_20869_2_not_null | CHECK |  |  |
| public.application_insights | 2200_20869_3_not_null | CHECK |  |  |
| public.application_insights | 2200_20869_4_not_null | CHECK |  |  |
| public.application_insights | 2200_20869_5_not_null | CHECK |  |  |
| public.application_insights | 2200_20869_6_not_null | CHECK |  |  |
| public.application_insights | application_insights_application_id_fkey | FOREIGN KEY | application_id | public.job_applications.id |
| public.application_insights | application_insights_pkey | PRIMARY KEY | id | public.application_insights.id |
| public.application_insights | application_insights_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.application_insights | unique_insight_per_application | UNIQUE | application_id | public.application_insights.application_id |
| public.auth_config | 2200_20878_1_not_null | CHECK |  |  |
| public.auth_config | 2200_20878_2_not_null | CHECK |  |  |
| public.auth_config | auth_config_key_key | UNIQUE | key | public.auth_config.key |
| public.auth_config | auth_config_pkey | PRIMARY KEY | id | public.auth_config.id |
| public.auth_deletion_queue | 2200_20885_1_not_null | CHECK |  |  |
| public.auth_deletion_queue | 2200_20885_2_not_null | CHECK |  |  |
| public.auth_deletion_queue | 2200_20885_3_not_null | CHECK |  |  |
| public.auth_deletion_queue | auth_deletion_queue_pkey | PRIMARY KEY | user_id | public.auth_deletion_queue.user_id |
| public.auth_deletion_queue | auth_deletion_queue_user_id_fkey | FOREIGN KEY | user_id |  |
| public.auth_deletion_queue | fk_auth_deletion_queue_user_id | FOREIGN KEY | user_id | public.profiles.id |
| public.avatar_oauth_backup | 2200_20891_1_not_null | CHECK |  |  |
| public.avatar_oauth_backup | avatar_oauth_backup_pkey | PRIMARY KEY | id | public.avatar_oauth_backup.id |
| public.avatar_oauth_backup | fk_avatar_oauth_backup_verified_by | FOREIGN KEY | verified_by | public.profiles.id |
| public.avatar_upload_log | 2200_20896_1_not_null | CHECK |  |  |
| public.avatar_upload_log | 2200_20896_2_not_null | CHECK |  |  |
| public.avatar_upload_log | 2200_20896_3_not_null | CHECK |  |  |
| public.avatar_upload_log | avatar_upload_log_pkey | PRIMARY KEY | id | public.avatar_upload_log.id |
| public.avatar_upload_log | avatar_upload_log_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.blocked_user_actions_log | 2200_20923_1_not_null | CHECK |  |  |
| public.blocked_user_actions_log | 2200_20923_2_not_null | CHECK |  |  |
| public.blocked_user_actions_log | 2200_20923_3_not_null | CHECK |  |  |
| public.blocked_user_actions_log | 2200_20923_4_not_null | CHECK |  |  |
| public.blocked_user_actions_log | 2200_20923_5_not_null | CHECK |  |  |
| public.blocked_user_actions_log | blocked_user_actions_log_action_type_check | CHECK |  | public.blocked_user_actions_log.action_type |
| public.blocked_user_actions_log | blocked_user_actions_log_performed_by_fkey | FOREIGN KEY | performed_by | public.profiles.id |
| public.blocked_user_actions_log | blocked_user_actions_log_pkey | PRIMARY KEY | id | public.blocked_user_actions_log.id |
| public.blocked_user_actions_log | blocked_user_actions_log_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.calendar_consent_audit | 2200_20931_1_not_null | CHECK |  |  |
| public.calendar_consent_audit | 2200_20931_2_not_null | CHECK |  |  |
| public.calendar_consent_audit | 2200_20931_3_not_null | CHECK |  |  |
| public.calendar_consent_audit | calendar_consent_audit_action_check | CHECK |  | public.calendar_consent_audit.action |
| public.calendar_consent_audit | calendar_consent_audit_pkey | PRIMARY KEY | id | public.calendar_consent_audit.id |
| public.calendar_consent_audit | calendar_consent_audit_user_fk | FOREIGN KEY | user_id | public.profiles.id |
| public.campaign_contributions | 2200_19319_1_not_null | CHECK |  |  |
| public.campaign_contributions | 2200_19319_2_not_null | CHECK |  |  |
| public.campaign_contributions | 2200_19319_3_not_null | CHECK |  |  |
| public.campaign_contributions | 2200_19319_4_not_null | CHECK |  |  |
| public.campaign_contributions | 2200_19319_5_not_null | CHECK |  |  |
| public.campaign_contributions | campaign_contributions_amount_check | CHECK |  | public.campaign_contributions.amount |
| public.campaign_contributions | campaign_contributions_campaign_id_fkey | FOREIGN KEY | campaign_id | public.group_campaigns.id |
| public.campaign_contributions | campaign_contributions_contributor_id_fkey | FOREIGN KEY | contributor_id | public.profiles.id |
| public.campaign_contributions | campaign_contributions_pkey | PRIMARY KEY | id | public.campaign_contributions.id |
| public.campaign_contributions | campaign_contributions_verified_by_fkey | FOREIGN KEY | verified_by | public.profiles.id |
| public.clarification_requests | 2200_20939_1_not_null | CHECK |  |  |
| public.clarification_requests | clarification_requests_pkey | PRIMARY KEY | id | public.clarification_requests.id |
| public.clarification_requests | clarification_requests_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.companies | 2200_20946_17_not_null | CHECK |  |  |
| public.companies | 2200_20946_1_not_null | CHECK |  |  |
| public.companies | 2200_20946_2_not_null | CHECK |  |  |
| public.companies | 2200_20946_4_not_null | CHECK |  |  |
| public.companies | 2200_20946_5_not_null | CHECK |  |  |
| public.companies | 2200_20946_7_not_null | CHECK |  |  |
| public.companies | 2200_20946_8_not_null | CHECK |  |  |
| public.companies | companies_created_by_fkey | FOREIGN KEY | created_by | public.profiles.id |
| public.companies | companies_name_key | UNIQUE | name | public.companies.name |
| public.companies | companies_pkey | PRIMARY KEY | id | public.companies.id |
| public.companies | companies_placement_owner_id_fkey | FOREIGN KEY | placement_owner_id | public.profiles.id |
| public.companies | companies_relationship_status_check | CHECK |  | public.companies.relationship_status |
| public.companies | companies_verification_status_check | CHECK |  | public.companies.verification_status |
| public.company_team_members | 2200_20961_1_not_null | CHECK |  |  |
| public.company_team_members | 2200_20961_2_not_null | CHECK |  |  |
| public.company_team_members | 2200_20961_3_not_null | CHECK |  |  |
| public.company_team_members | 2200_20961_4_not_null | CHECK |  |  |
| public.company_team_members | company_team_members_company_id_fkey | FOREIGN KEY | company_id | public.companies.id |
| public.company_team_members | company_team_members_company_id_user_id_key | UNIQUE | company_id | public.company_team_members.company_id |
| public.company_team_members | company_team_members_company_id_user_id_key | UNIQUE | user_id | public.company_team_members.company_id |
| public.company_team_members | company_team_members_company_id_user_id_key | UNIQUE | user_id | public.company_team_members.user_id |
| public.company_team_members | company_team_members_company_id_user_id_key | UNIQUE | company_id | public.company_team_members.user_id |
| public.company_team_members | company_team_members_invited_by_fkey | FOREIGN KEY | invited_by | public.profiles.id |
| public.company_team_members | company_team_members_pkey | PRIMARY KEY | id | public.company_team_members.id |
| public.company_team_members | company_team_members_role_check | CHECK |  | public.company_team_members.role |
| public.company_team_members | company_team_members_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.connections | 2200_20337_1_not_null | CHECK |  |  |
| public.connections | connections_no_self | CHECK |  | public.connections.recipient_id |
| public.connections | connections_no_self | CHECK |  | public.connections.requester_id |
| public.connections | connections_pkey | PRIMARY KEY | id | public.connections.id |
| public.connections | connections_recipient_id_fkey | FOREIGN KEY | recipient_id | public.profiles.id |
| public.connections | connections_requester_id_fkey | FOREIGN KEY | requester_id | public.profiles.id |
| public.connections | connections_status_check | CHECK |  | public.connections.status |
| public.connections | different_requester_recipient | CHECK |  | public.connections.recipient_id |
| public.connections | different_requester_recipient | CHECK |  | public.connections.requester_id |
| public.consent_versions | 2200_20974_1_not_null | CHECK |  |  |
| public.consent_versions | 2200_20974_2_not_null | CHECK |  |  |
| public.consent_versions | 2200_20974_3_not_null | CHECK |  |  |
| public.consent_versions | 2200_20974_4_not_null | CHECK |  |  |
| public.consent_versions | 2200_20974_5_not_null | CHECK |  |  |
| public.consent_versions | 2200_20974_7_not_null | CHECK |  |  |
| public.consent_versions | consent_versions_pkey | PRIMARY KEY | id | public.consent_versions.id |
| public.consent_versions | consent_versions_policy_type_check | CHECK |  | public.consent_versions.policy_type |
| public.consent_versions | consent_versions_policy_type_version_key | UNIQUE | policy_type | public.consent_versions.version |
| public.consent_versions | consent_versions_policy_type_version_key | UNIQUE | version | public.consent_versions.version |
| public.consent_versions | consent_versions_policy_type_version_key | UNIQUE | policy_type | public.consent_versions.policy_type |
| public.consent_versions | consent_versions_policy_type_version_key | UNIQUE | version | public.consent_versions.policy_type |
| public.contact_submissions | 2200_20984_1_not_null | CHECK |  |  |
| public.contact_submissions | 2200_20984_2_not_null | CHECK |  |  |
| public.contact_submissions | 2200_20984_3_not_null | CHECK |  |  |
| public.contact_submissions | 2200_20984_5_not_null | CHECK |  |  |
| public.contact_submissions | 2200_20984_6_not_null | CHECK |  |  |
| public.contact_submissions | 2200_20984_7_not_null | CHECK |  |  |
| public.contact_submissions | 2200_20984_8_not_null | CHECK |  |  |
| public.contact_submissions | 2200_20984_9_not_null | CHECK |  |  |
| public.contact_submissions | contact_submissions_pkey | PRIMARY KEY | id | public.contact_submissions.id |
| public.content_approvals | 2200_20993_10_not_null | CHECK |  |  |
| public.content_approvals | 2200_20993_1_not_null | CHECK |  |  |
| public.content_approvals | 2200_20993_3_not_null | CHECK |  |  |
| public.content_approvals | 2200_20993_5_not_null | CHECK |  |  |
| public.content_approvals | 2200_20993_7_not_null | CHECK |  |  |
| public.content_approvals | content_approvals_creator_id_fkey | FOREIGN KEY | creator_id | public.profiles.id |
| public.content_approvals | content_approvals_pkey | PRIMARY KEY | id | public.content_approvals.id |
| public.content_approvals | content_approvals_reviewer_id_fkey | FOREIGN KEY | reviewer_id | public.profiles.id |
| public.content_approvals | content_approvals_status_check | CHECK |  | public.content_approvals.status |
| public.conversation_members | 2200_21003_1_not_null | CHECK |  |  |
| public.conversation_members | 2200_21003_2_not_null | CHECK |  |  |
| public.conversation_members | conversation_members_conversation_id_fkey | FOREIGN KEY | conversation_id | public.conversations.id |
| public.conversation_members | conversation_members_pkey | PRIMARY KEY | user_id | public.conversation_members.conversation_id |
| public.conversation_members | conversation_members_pkey | PRIMARY KEY | conversation_id | public.conversation_members.conversation_id |
| public.conversation_members | conversation_members_pkey | PRIMARY KEY | user_id | public.conversation_members.user_id |
| public.conversation_members | conversation_members_pkey | PRIMARY KEY | conversation_id | public.conversation_members.user_id |
| public.conversation_members | conversation_members_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.conversation_participants | 2200_21007_1_not_null | CHECK |  |  |
| public.conversation_participants | 2200_21007_2_not_null | CHECK |  |  |
| public.conversation_participants | 2200_21007_3_not_null | CHECK |  |  |
| public.conversation_participants | conversation_participants_conversation_id_fkey | FOREIGN KEY | conversation_id | public.conversations.id |
| public.conversation_participants | conversation_participants_pkey | PRIMARY KEY | conversation_id | public.conversation_participants.user_id |
| public.conversation_participants | conversation_participants_pkey | PRIMARY KEY | conversation_id | public.conversation_participants.conversation_id |
| public.conversation_participants | conversation_participants_pkey | PRIMARY KEY | user_id | public.conversation_participants.conversation_id |
| public.conversation_participants | conversation_participants_pkey | PRIMARY KEY | user_id | public.conversation_participants.user_id |
| public.conversation_participants | conversation_participants_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.conversations | 2200_21011_1_not_null | CHECK |  |  |
| public.conversations | 2200_21011_2_not_null | CHECK |  |  |
| public.conversations | 2200_21011_3_not_null | CHECK |  |  |
| public.conversations | 2200_21011_8_not_null | CHECK |  |  |
| public.conversations | conversations_mentorship_relationship_id_fkey | FOREIGN KEY | mentorship_relationship_id | public.mentorship_relationships.id |
| public.conversations | conversations_participant_1_fkey | FOREIGN KEY | participant_1 | public.profiles.id |
| public.conversations | conversations_participant_2_fkey | FOREIGN KEY | participant_2 | public.profiles.id |
| public.conversations | conversations_pkey | PRIMARY KEY | id | public.conversations.id |
| public.cookie_consent_logs | 2200_21019_11_not_null | CHECK |  |  |
| public.cookie_consent_logs | 2200_21019_1_not_null | CHECK |  |  |
| public.cookie_consent_logs | 2200_21019_4_not_null | CHECK |  |  |
| public.cookie_consent_logs | 2200_21019_5_not_null | CHECK |  |  |
| public.cookie_consent_logs | 2200_21019_6_not_null | CHECK |  |  |
| public.cookie_consent_logs | 2200_21019_7_not_null | CHECK |  |  |
| public.cookie_consent_logs | cookie_consent_logs_pkey | PRIMARY KEY | id | public.cookie_consent_logs.id |
| public.cookie_consent_logs | cookie_consent_logs_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.cron_execution_log | 2200_21028_1_not_null | CHECK |  |  |
| public.cron_execution_log | 2200_21028_2_not_null | CHECK |  |  |
| public.cron_execution_log | 2200_21028_3_not_null | CHECK |  |  |
| public.cron_execution_log | 2200_21028_5_not_null | CHECK |  |  |
| public.cron_execution_log | 2200_21028_8_not_null | CHECK |  |  |
| public.cron_execution_log | cron_execution_log_pkey | PRIMARY KEY | id | public.cron_execution_log.id |
| public.cron_execution_log | cron_execution_log_status_check | CHECK |  | public.cron_execution_log.status |
| public.csv_import_history | 2200_21038_15_not_null | CHECK |  |  |
| public.csv_import_history | 2200_21038_1_not_null | CHECK |  |  |
| public.csv_import_history | 2200_21038_2_not_null | CHECK |  |  |
| public.csv_import_history | 2200_21038_3_not_null | CHECK |  |  |
| public.csv_import_history | 2200_21038_4_not_null | CHECK |  |  |
| public.csv_import_history | 2200_21038_5_not_null | CHECK |  |  |
| public.csv_import_history | 2200_21038_7_not_null | CHECK |  |  |
| public.csv_import_history | 2200_21038_8_not_null | CHECK |  |  |
| public.csv_import_history | chk_duplicate_strategy | CHECK |  | public.csv_import_history.duplicate_strategy |
| public.csv_import_history | chk_validation_mode | CHECK |  | public.csv_import_history.validation_mode |
| public.csv_import_history | csv_import_history_pkey | PRIMARY KEY | id | public.csv_import_history.id |
| public.dashboard_preferences | 2200_21052_1_not_null | CHECK |  |  |
| public.dashboard_preferences | 2200_21052_2_not_null | CHECK |  |  |
| public.dashboard_preferences | 2200_21052_3_not_null | CHECK |  |  |
| public.dashboard_preferences | 2200_21052_4_not_null | CHECK |  |  |
| public.dashboard_preferences | dashboard_preferences_pkey | PRIMARY KEY | user_id | public.dashboard_preferences.user_id |
| public.dashboard_preferences | dashboard_preferences_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.dashboard_rate_limits | 2200_21060_1_not_null | CHECK |  |  |
| public.dashboard_rate_limits | 2200_21060_2_not_null | CHECK |  |  |
| public.dashboard_rate_limits | 2200_21060_3_not_null | CHECK |  |  |
| public.dashboard_rate_limits | 2200_21060_4_not_null | CHECK |  |  |
| public.dashboard_rate_limits | 2200_21060_5_not_null | CHECK |  |  |
| public.dashboard_rate_limits | 2200_21060_6_not_null | CHECK |  |  |
| public.dashboard_rate_limits | dashboard_rate_limits_pkey | PRIMARY KEY | user_id | public.dashboard_rate_limits.user_id |
| public.dashboard_rate_limits | dashboard_rate_limits_pkey | PRIMARY KEY | rpc_name | public.dashboard_rate_limits.rpc_name |
| public.dashboard_rate_limits | dashboard_rate_limits_pkey | PRIMARY KEY | user_id | public.dashboard_rate_limits.rpc_name |
| public.dashboard_rate_limits | dashboard_rate_limits_pkey | PRIMARY KEY | rpc_name | public.dashboard_rate_limits.user_id |
| public.dashboard_rate_limits | dashboard_rate_limits_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.data_subject_requests | 2200_21069_1_not_null | CHECK |  |  |
| public.data_subject_requests | 2200_21069_2_not_null | CHECK |  |  |
| public.data_subject_requests | 2200_21069_3_not_null | CHECK |  |  |
| public.data_subject_requests | 2200_21069_4_not_null | CHECK |  |  |
| public.data_subject_requests | 2200_21069_8_not_null | CHECK |  |  |
| public.data_subject_requests | 2200_21069_9_not_null | CHECK |  |  |
| public.data_subject_requests | data_subject_requests_pkey | PRIMARY KEY | id | public.data_subject_requests.id |
| public.data_subject_requests | data_subject_requests_request_type_check | CHECK |  | public.data_subject_requests.request_type |
| public.data_subject_requests | data_subject_requests_status_check | CHECK |  | public.data_subject_requests.status |
| public.data_subject_requests | data_subject_requests_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.data_subject_requests | dsr_admin_notes_length_check | CHECK |  | public.data_subject_requests.admin_notes |
| public.data_validation_runs | 2200_21082_1_not_null | CHECK |  |  |
| public.data_validation_runs | 2200_21082_3_not_null | CHECK |  |  |
| public.data_validation_runs | 2200_21082_4_not_null | CHECK |  |  |
| public.data_validation_runs | 2200_21082_6_not_null | CHECK |  |  |
| public.data_validation_runs | chk_validation_run_status | CHECK |  | public.data_validation_runs.status |
| public.data_validation_runs | data_validation_runs_pkey | PRIMARY KEY | id | public.data_validation_runs.id |
| public.data_validation_runs | data_validation_runs_run_by_fkey | FOREIGN KEY | run_by | public.profiles.id |
| public.degree_programs | 2200_21093_1_not_null | CHECK |  |  |
| public.degree_programs | 2200_21093_2_not_null | CHECK |  |  |
| public.degree_programs | degree_programs_label_key | UNIQUE | label | public.degree_programs.label |
| public.degree_programs | degree_programs_pkey | PRIMARY KEY | code | public.degree_programs.code |
| public.degrees | 2200_21098_1_not_null | CHECK |  |  |
| public.degrees | 2200_21098_2_not_null | CHECK |  |  |
| public.degrees | degrees_pkey | PRIMARY KEY | code | public.degrees.code |
| public.deletion_queue | 2200_21103_1_not_null | CHECK |  |  |
| public.deletion_queue | 2200_21103_2_not_null | CHECK |  |  |
| public.deletion_queue | 2200_21103_4_not_null | CHECK |  |  |
| public.deletion_queue | 2200_21103_6_not_null | CHECK |  |  |
| public.deletion_queue | deletion_queue_pkey | PRIMARY KEY | id | public.deletion_queue.id |
| public.deletion_queue | fk_deletion_queue_user_id | FOREIGN KEY | user_id | public.profiles.id |
| public.departments | 2200_21111_1_not_null | CHECK |  |  |
| public.departments | 2200_21111_2_not_null | CHECK |  |  |
| public.departments | 2200_21111_3_not_null | CHECK |  |  |
| public.departments | 2200_21111_4_not_null | CHECK |  |  |
| public.departments | 2200_21111_5_not_null | CHECK |  |  |
| public.departments | 2200_21111_7_not_null | CHECK |  |  |
| public.departments | departments_degree_code_fkey | FOREIGN KEY | degree_code | public.degrees.code |
| public.departments | departments_degree_code_name_key | UNIQUE | name | public.departments.name |
| public.departments | departments_degree_code_name_key | UNIQUE | degree_code | public.departments.degree_code |
| public.departments | departments_degree_code_name_key | UNIQUE | name | public.departments.degree_code |
| public.departments | departments_degree_code_name_key | UNIQUE | degree_code | public.departments.name |
| public.departments | departments_pkey | PRIMARY KEY | id | public.departments.id |
| public.directory_audit_logs | 2200_21143_10_not_null | CHECK |  |  |
| public.directory_audit_logs | 2200_21143_1_not_null | CHECK |  |  |
| public.directory_audit_logs | 2200_21143_2_not_null | CHECK |  |  |
| public.directory_audit_logs | 2200_21143_3_not_null | CHECK |  |  |
| public.directory_audit_logs | 2200_21143_8_not_null | CHECK |  |  |
| public.directory_audit_logs | 2200_21143_9_not_null | CHECK |  |  |
| public.directory_audit_logs | directory_audit_logs_action_check | CHECK |  | public.directory_audit_logs.action |
| public.directory_audit_logs | directory_audit_logs_actor_id_fkey | FOREIGN KEY | actor_id |  |
| public.directory_audit_logs | directory_audit_logs_pkey | PRIMARY KEY | id | public.directory_audit_logs.id |
| public.directory_audit_logs | directory_audit_logs_target_profile_id_fkey | FOREIGN KEY | target_profile_id | public.profiles.id |
| public.dm_messages | 2200_20436_1_not_null | CHECK |  |  |
| public.dm_messages | 2200_20436_2_not_null | CHECK |  |  |
| public.dm_messages | 2200_20436_3_not_null | CHECK |  |  |
| public.dm_messages | 2200_20436_4_not_null | CHECK |  |  |
| public.dm_messages | 2200_20436_5_not_null | CHECK |  |  |
| public.dm_messages | dm_messages_body_check | CHECK |  | public.dm_messages.body |
| public.dm_messages | dm_messages_pkey | PRIMARY KEY | id | public.dm_messages.id |
| public.dm_messages | dm_messages_sender_id_fkey | FOREIGN KEY | sender_id | public.profiles.id |
| public.dm_messages | dm_messages_thread_id_fkey | FOREIGN KEY | thread_id | public.dm_threads.id |
| public.dm_messages | fk_dm_messages_thread | FOREIGN KEY | thread_id | public.dm_threads.id |
| public.dm_messages | uq_dm_messages_dedupe | UNIQUE | thread_id | public.dm_messages.sender_id |
| public.dm_messages | uq_dm_messages_dedupe | UNIQUE | thread_id | public.dm_messages.thread_id |
| public.dm_messages | uq_dm_messages_dedupe | UNIQUE | sender_id | public.dm_messages.thread_id |
| public.dm_messages | uq_dm_messages_dedupe | UNIQUE | client_id | public.dm_messages.thread_id |
| public.dm_messages | uq_dm_messages_dedupe | UNIQUE | sender_id | public.dm_messages.sender_id |
| public.dm_messages | uq_dm_messages_dedupe | UNIQUE | client_id | public.dm_messages.sender_id |
| public.dm_messages | uq_dm_messages_dedupe | UNIQUE | thread_id | public.dm_messages.client_id |
| public.dm_messages | uq_dm_messages_dedupe | UNIQUE | sender_id | public.dm_messages.client_id |
| public.dm_messages | uq_dm_messages_dedupe | UNIQUE | client_id | public.dm_messages.client_id |
| public.dm_participants | 2200_21159_1_not_null | CHECK |  |  |
| public.dm_participants | 2200_21159_2_not_null | CHECK |  |  |
| public.dm_participants | 2200_21159_3_not_null | CHECK |  |  |
| public.dm_participants | dm_participants_pkey | PRIMARY KEY | user_id | public.dm_participants.thread_id |
| public.dm_participants | dm_participants_pkey | PRIMARY KEY | user_id | public.dm_participants.user_id |
| public.dm_participants | dm_participants_pkey | PRIMARY KEY | thread_id | public.dm_participants.user_id |
| public.dm_participants | dm_participants_pkey | PRIMARY KEY | thread_id | public.dm_participants.thread_id |
| public.dm_participants | dm_participants_thread_id_fkey | FOREIGN KEY | thread_id | public.dm_threads.id |
| public.dm_participants | fk_dm_participants_thread | FOREIGN KEY | thread_id | public.dm_threads.id |
| public.dm_threads | 2200_21165_1_not_null | CHECK |  |  |
| public.dm_threads | 2200_21165_2_not_null | CHECK |  |  |
| public.dm_threads | 2200_21165_3_not_null | CHECK |  |  |
| public.dm_threads | 2200_21165_4_not_null | CHECK |  |  |
| public.dm_threads | 2200_21165_9_not_null | CHECK |  |  |
| public.dm_threads | dm_threads_context_type_check | CHECK |  | public.dm_threads.context_type |
| public.dm_threads | dm_threads_pkey | PRIMARY KEY | id | public.dm_threads.id |
| public.dm_threads | dm_threads_user_a_fkey | FOREIGN KEY | user_a | public.profiles.id |
| public.dm_threads | dm_threads_user_b_fkey | FOREIGN KEY | user_b | public.profiles.id |
| public.dm_threads | ux_dm_threads_pair | UNIQUE | user_a | public.dm_threads.user_b |
| public.dm_threads | ux_dm_threads_pair | UNIQUE | user_b | public.dm_threads.user_a |
| public.dm_threads | ux_dm_threads_pair | UNIQUE | user_a | public.dm_threads.user_a |
| public.dm_threads | ux_dm_threads_pair | UNIQUE | user_b | public.dm_threads.user_b |
| public.education_history | 2200_21174_1_not_null | CHECK |  |  |
| public.education_history | 2200_21174_3_not_null | CHECK |  |  |
| public.education_history | 2200_21174_4_not_null | CHECK |  |  |
| public.education_history | education_history_pkey | PRIMARY KEY | id | public.education_history.id |
| public.education_history | education_history_profile_id_fkey | FOREIGN KEY | profile_id | public.profiles.id |
| public.education_history | education_history_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.email_action_tokens | 2200_21183_1_not_null | CHECK |  |  |
| public.email_action_tokens | 2200_21183_2_not_null | CHECK |  |  |
| public.email_action_tokens | 2200_21183_3_not_null | CHECK |  |  |
| public.email_action_tokens | 2200_21183_4_not_null | CHECK |  |  |
| public.email_action_tokens | 2200_21183_5_not_null | CHECK |  |  |
| public.email_action_tokens | 2200_21183_6_not_null | CHECK |  |  |
| public.email_action_tokens | 2200_21183_7_not_null | CHECK |  |  |
| public.email_action_tokens | 2200_21183_9_not_null | CHECK |  |  |
| public.email_action_tokens | email_action_tokens_action_type_check | CHECK |  | public.email_action_tokens.action_type |
| public.email_action_tokens | email_action_tokens_created_by_fkey | FOREIGN KEY | created_by | public.profiles.id |
| public.email_action_tokens | email_action_tokens_pkey | PRIMARY KEY | id | public.email_action_tokens.id |
| public.email_action_tokens | email_action_tokens_token_key | UNIQUE | token | public.email_action_tokens.token |
| public.email_consent_audit | 2200_21194_1_not_null | CHECK |  |  |
| public.email_consent_audit | 2200_21194_4_not_null | CHECK |  |  |
| public.email_consent_audit | email_consent_audit_pkey | PRIMARY KEY | id | public.email_consent_audit.id |
| public.email_consent_audit | email_consent_audit_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.email_logs | 2200_21202_1_not_null | CHECK |  |  |
| public.email_logs | 2200_21202_28_not_null | CHECK |  |  |
| public.email_logs | 2200_21202_2_not_null | CHECK |  |  |
| public.email_logs | 2200_21202_3_not_null | CHECK |  |  |
| public.email_logs | email_logs_delivery_status_check | CHECK |  | public.email_logs.delivery_status |
| public.email_logs | email_logs_pkey | PRIMARY KEY | id | public.email_logs.id |
| public.email_logs | email_logs_queue_id_fkey | FOREIGN KEY | queue_id | public.email_queue.id |
| public.email_logs | email_logs_recipient_user_id_fkey | FOREIGN KEY | recipient_user_id | public.profiles.id |
| public.email_logs | email_logs_status_check | CHECK |  | public.email_logs.status |
| public.email_preferences | 2200_21215_1_not_null | CHECK |  |  |
| public.email_preferences | 2200_21215_2_not_null | CHECK |  |  |
| public.email_preferences | email_preferences_pkey | PRIMARY KEY | id | public.email_preferences.id |
| public.email_preferences | email_preferences_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.email_preferences | email_preferences_user_id_key | UNIQUE | user_id | public.email_preferences.user_id |
| public.email_queue | 2200_21232_1_not_null | CHECK |  |  |
| public.email_queue | 2200_21232_23_not_null | CHECK |  |  |
| public.email_queue | 2200_21232_2_not_null | CHECK |  |  |
| public.email_queue | check_email_queue_status | CHECK |  | public.email_queue.status |
| public.email_queue | email_queue_idempotency_key_key | UNIQUE | idempotency_key | public.email_queue.idempotency_key |
| public.email_queue | email_queue_pkey | PRIMARY KEY | id | public.email_queue.id |
| public.email_queue | email_queue_recipient_user_id_fkey | FOREIGN KEY | recipient_user_id | public.profiles.id |
| public.email_queue | email_queue_status_check | CHECK |  | public.email_queue.status |
| public.email_queue | email_queue_template_id_fkey | FOREIGN KEY | template_id | public.email_templates.id |
| public.email_rate_limits | 2200_21251_1_not_null | CHECK |  |  |
| public.email_rate_limits | 2200_21251_2_not_null | CHECK |  |  |
| public.email_rate_limits | 2200_21251_3_not_null | CHECK |  |  |
| public.email_rate_limits | 2200_21251_4_not_null | CHECK |  |  |
| public.email_rate_limits | 2200_21251_5_not_null | CHECK |  |  |
| public.email_rate_limits | email_rate_limits_pkey | PRIMARY KEY | id | public.email_rate_limits.id |
| public.email_suppression | 2200_21261_1_not_null | CHECK |  |  |
| public.email_suppression | 2200_21261_2_not_null | CHECK |  |  |
| public.email_suppression | 2200_21261_4_not_null | CHECK |  |  |
| public.email_suppression | email_suppression_created_by_fkey | FOREIGN KEY | created_by | public.profiles.id |
| public.email_suppression | email_suppression_email_key | UNIQUE | email | public.email_suppression.email |
| public.email_suppression | email_suppression_pkey | PRIMARY KEY | id | public.email_suppression.id |
| public.email_suppression | email_suppression_reason_check | CHECK |  | public.email_suppression.reason |
| public.email_suppression | email_suppression_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.email_template_versions | 2200_21271_1_not_null | CHECK |  |  |
| public.email_template_versions | 2200_21271_3_not_null | CHECK |  |  |
| public.email_template_versions | 2200_21271_4_not_null | CHECK |  |  |
| public.email_template_versions | 2200_21271_5_not_null | CHECK |  |  |
| public.email_template_versions | email_template_versions_changed_by_fkey | FOREIGN KEY | changed_by | public.profiles.id |
| public.email_template_versions | email_template_versions_pkey | PRIMARY KEY | id | public.email_template_versions.id |
| public.email_template_versions | email_template_versions_template_id_fkey | FOREIGN KEY | template_id | public.email_templates.id |
| public.email_template_versions | email_template_versions_template_key_version_key | UNIQUE | template_key | public.email_template_versions.version |
| public.email_template_versions | email_template_versions_template_key_version_key | UNIQUE | template_key | public.email_template_versions.template_key |
| public.email_template_versions | email_template_versions_template_key_version_key | UNIQUE | version | public.email_template_versions.template_key |
| public.email_template_versions | email_template_versions_template_key_version_key | UNIQUE | version | public.email_template_versions.version |
| public.email_templates | 2200_19673_1_not_null | CHECK |  |  |
| public.email_templates | 2200_19673_2_not_null | CHECK |  |  |
| public.email_templates | 2200_19673_3_not_null | CHECK |  |  |
| public.email_templates | 2200_19673_4_not_null | CHECK |  |  |
| public.email_templates | email_templates_created_by_fkey | FOREIGN KEY | created_by | public.profiles.id |
| public.email_templates | email_templates_pkey | PRIMARY KEY | id | public.email_templates.id |
| public.email_templates | email_templates_template_key_key | UNIQUE | template_key | public.email_templates.template_key |
| public.email_webhook_events | 2200_21279_1_not_null | CHECK |  |  |
| public.email_webhook_events | 2200_21279_3_not_null | CHECK |  |  |
| public.email_webhook_events | 2200_21279_4_not_null | CHECK |  |  |
| public.email_webhook_events | 2200_21279_6_not_null | CHECK |  |  |
| public.email_webhook_events | email_webhook_events_event_id_key | UNIQUE | event_id | public.email_webhook_events.event_id |
| public.email_webhook_events | email_webhook_events_pkey | PRIMARY KEY | id | public.email_webhook_events.id |
| public.employer_pipeline_stages | 2200_21288_1_not_null | CHECK |  |  |
| public.employer_pipeline_stages | 2200_21288_2_not_null | CHECK |  |  |
| public.employer_pipeline_stages | 2200_21288_3_not_null | CHECK |  |  |
| public.employer_pipeline_stages | 2200_21288_4_not_null | CHECK |  |  |
| public.employer_pipeline_stages | 2200_21288_7_not_null | CHECK |  |  |
| public.employer_pipeline_stages | employer_pipeline_stages_company_id_fkey | FOREIGN KEY | company_id | public.companies.id |
| public.employer_pipeline_stages | employer_pipeline_stages_company_id_stage_key_key | UNIQUE | company_id | public.employer_pipeline_stages.stage_key |
| public.employer_pipeline_stages | employer_pipeline_stages_company_id_stage_key_key | UNIQUE | company_id | public.employer_pipeline_stages.company_id |
| public.employer_pipeline_stages | employer_pipeline_stages_company_id_stage_key_key | UNIQUE | stage_key | public.employer_pipeline_stages.stage_key |
| public.employer_pipeline_stages | employer_pipeline_stages_company_id_stage_key_key | UNIQUE | stage_key | public.employer_pipeline_stages.company_id |
| public.employer_pipeline_stages | employer_pipeline_stages_pkey | PRIMARY KEY | id | public.employer_pipeline_stages.id |
| public.environment_marker | 2200_21301_1_not_null | CHECK |  |  |
| public.environment_marker | 2200_21301_2_not_null | CHECK |  |  |
| public.environment_marker | 2200_21301_3_not_null | CHECK |  |  |
| public.environment_marker | 2200_21301_4_not_null | CHECK |  |  |
| public.environment_marker | 2200_21301_5_not_null | CHECK |  |  |
| public.environment_marker | environment_marker_pkey | PRIMARY KEY | id | public.environment_marker.id |
| public.environment_marker | only_one_environment_marker | CHECK |  | public.environment_marker.id |
| public.event_attendees | 2200_20901_10_not_null | CHECK |  |  |
| public.event_attendees | 2200_20901_1_not_null | CHECK |  |  |
| public.event_attendees | 2200_20901_2_not_null | CHECK |  |  |
| public.event_attendees | 2200_20901_4_not_null | CHECK |  |  |
| public.event_attendees | 2200_20901_5_not_null | CHECK |  |  |
| public.event_attendees | 2200_20901_6_not_null | CHECK |  |  |
| public.event_attendees | event_attendees_attendee_id_fkey | FOREIGN KEY | attendee_id | public.profiles.id |
| public.event_attendees | event_attendees_event_id_attendee_id_key | UNIQUE | event_id | public.event_attendees.attendee_id |
| public.event_attendees | event_attendees_event_id_attendee_id_key | UNIQUE | event_id | public.event_attendees.event_id |
| public.event_attendees | event_attendees_event_id_attendee_id_key | UNIQUE | attendee_id | public.event_attendees.event_id |
| public.event_attendees | event_attendees_event_id_attendee_id_key | UNIQUE | attendee_id | public.event_attendees.attendee_id |
| public.event_attendees | event_attendees_event_id_fkey | FOREIGN KEY | event_id | public.events.id |
| public.event_attendees | event_attendees_event_id_user_id_key | UNIQUE | event_id | public.event_attendees.event_id |
| public.event_attendees | event_attendees_event_id_user_id_key | UNIQUE | user_id | public.event_attendees.event_id |
| public.event_attendees | event_attendees_event_id_user_id_key | UNIQUE | event_id | public.event_attendees.user_id |
| public.event_attendees | event_attendees_event_id_user_id_key | UNIQUE | user_id | public.event_attendees.user_id |
| public.event_attendees | event_attendees_pkey | PRIMARY KEY | id | public.event_attendees.id |
| public.event_attendees | event_attendees_user_id_fkey | FOREIGN KEY | user_id |  |
| public.event_feedback | 2200_21121_1_not_null | CHECK |  |  |
| public.event_feedback | chk_communication_rating | CHECK |  | public.event_feedback.communication_rating |
| public.event_feedback | chk_content_rating | CHECK |  | public.event_feedback.content_rating |
| public.event_feedback | chk_logistics_rating | CHECK |  | public.event_feedback.logistics_rating |
| public.event_feedback | chk_overall_rating | CHECK |  | public.event_feedback.overall_rating |
| public.event_feedback | chk_speakers_rating | CHECK |  | public.event_feedback.speakers_rating |
| public.event_feedback | chk_venue_rating | CHECK |  | public.event_feedback.venue_rating |
| public.event_feedback | event_feedback_event_id_fkey | FOREIGN KEY | event_id | public.events.id |
| public.event_feedback | event_feedback_pkey | PRIMARY KEY | id | public.event_feedback.id |
| public.event_feedback | event_feedback_rating_check | CHECK |  | public.event_feedback.rating |
| public.event_feedback | event_feedback_rating_range | CHECK |  | public.event_feedback.rating |
| public.event_feedback | event_feedback_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.event_feedback | uq_event_feedback_user_event | UNIQUE | user_id | public.event_feedback.user_id |
| public.event_feedback | uq_event_feedback_user_event | UNIQUE | event_id | public.event_feedback.user_id |
| public.event_feedback | uq_event_feedback_user_event | UNIQUE | event_id | public.event_feedback.event_id |
| public.event_feedback | uq_event_feedback_user_event | UNIQUE | user_id | public.event_feedback.event_id |
| public.event_groups | 2200_21316_1_not_null | CHECK |  |  |
| public.event_groups | 2200_21316_2_not_null | CHECK |  |  |
| public.event_groups | 2200_21316_3_not_null | CHECK |  |  |
| public.event_groups | 2200_21316_4_not_null | CHECK |  |  |
| public.event_groups | 2200_21316_5_not_null | CHECK |  |  |
| public.event_groups | event_groups_created_by_fkey | FOREIGN KEY | created_by |  |
| public.event_groups | event_groups_event_id_fkey | FOREIGN KEY | event_id | public.events.id |
| public.event_groups | event_groups_event_id_group_id_key | UNIQUE | event_id | public.event_groups.group_id |
| public.event_groups | event_groups_event_id_group_id_key | UNIQUE | group_id | public.event_groups.event_id |
| public.event_groups | event_groups_event_id_group_id_key | UNIQUE | event_id | public.event_groups.event_id |
| public.event_groups | event_groups_event_id_group_id_key | UNIQUE | group_id | public.event_groups.group_id |
| public.event_groups | event_groups_pkey | PRIMARY KEY | id | public.event_groups.id |
| public.event_groups | fk_event_groups_group_id | FOREIGN KEY | group_id | public.groups.id |
| public.event_payment_records | 2200_19332_1_not_null | CHECK |  |  |
| public.event_payment_records | 2200_19332_2_not_null | CHECK |  |  |
| public.event_payment_records | 2200_19332_3_not_null | CHECK |  |  |
| public.event_payment_records | 2200_19332_4_not_null | CHECK |  |  |
| public.event_payment_records | 2200_19332_5_not_null | CHECK |  |  |
| public.event_payment_records | event_payment_records_amount_check | CHECK |  | public.event_payment_records.amount |
| public.event_payment_records | event_payment_records_event_id_fkey | FOREIGN KEY | event_id | public.events.id |
| public.event_payment_records | event_payment_records_pkey | PRIMARY KEY | id | public.event_payment_records.id |
| public.event_payment_records | event_payment_records_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.event_payment_records | event_payment_records_verified_by_fkey | FOREIGN KEY | verified_by | public.profiles.id |
| public.event_payment_settings | 2200_19698_1_not_null | CHECK |  |  |
| public.event_payment_settings | 2200_19698_2_not_null | CHECK |  |  |
| public.event_payment_settings | 2200_19698_5_not_null | CHECK |  |  |
| public.event_payment_settings | event_payment_settings_amount_check | CHECK |  | public.event_payment_settings.amount |
| public.event_payment_settings | event_payment_settings_event_id_fkey | FOREIGN KEY | event_id | public.events.id |
| public.event_payment_settings | event_payment_settings_event_id_key | UNIQUE | event_id | public.event_payment_settings.event_id |
| public.event_payment_settings | event_payment_settings_pkey | PRIMARY KEY | id | public.event_payment_settings.id |
| public.event_rsvps | 2200_21322_1_not_null | CHECK |  |  |
| public.event_rsvps | 2200_21322_2_not_null | CHECK |  |  |
| public.event_rsvps | 2200_21322_3_not_null | CHECK |  |  |
| public.event_rsvps | 2200_21322_4_not_null | CHECK |  |  |
| public.event_rsvps | 2200_21322_6_not_null | CHECK |  |  |
| public.event_rsvps | event_rsvps_event_id_fkey | FOREIGN KEY | event_id | public.events.id |
| public.event_rsvps | event_rsvps_event_id_user_id_key | UNIQUE | event_id | public.event_rsvps.event_id |
| public.event_rsvps | event_rsvps_event_id_user_id_key | UNIQUE | user_id | public.event_rsvps.event_id |
| public.event_rsvps | event_rsvps_event_id_user_id_key | UNIQUE | user_id | public.event_rsvps.user_id |
| public.event_rsvps | event_rsvps_event_id_user_id_key | UNIQUE | event_id | public.event_rsvps.user_id |
| public.event_rsvps | event_rsvps_pkey | PRIMARY KEY | id | public.event_rsvps.id |
| public.event_rsvps | event_rsvps_user_id_fkey | FOREIGN KEY | user_id |  |
| public.events | 2200_20398_11_not_null | CHECK |  |  |
| public.events | 2200_20398_14_not_null | CHECK |  |  |
| public.events | 2200_20398_1_not_null | CHECK |  |  |
| public.events | 2200_20398_2_not_null | CHECK |  |  |
| public.events | 2200_20398_49_not_null | CHECK |  |  |
| public.events | 2200_20398_4_not_null | CHECK |  |  |
| public.events | 2200_20398_58_not_null | CHECK |  |  |
| public.events | 2200_20398_5_not_null | CHECK |  |  |
| public.events | 2200_20398_63_not_null | CHECK |  |  |
| public.events | 2200_20398_6_not_null | CHECK |  |  |
| public.events | 2200_20398_7_not_null | CHECK |  |  |
| public.events | ck_events_is_approved_consistent | CHECK |  | public.events.is_approved |
| public.events | ck_events_is_approved_consistent | CHECK |  | public.events.approval_status |
| public.events | events_group_id_fkey | FOREIGN KEY | group_id | public.groups.id |
| public.events | events_pkey | PRIMARY KEY | id | public.events.id |
| public.events | events_reviewed_by_fkey | FOREIGN KEY | reviewed_by | public.profiles.id |
| public.events | events_slug_unique | UNIQUE | slug | public.events.slug |
| public.events | events_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.export_audit_logs | 2200_21343_10_not_null | CHECK |  |  |
| public.export_audit_logs | 2200_21343_15_not_null | CHECK |  |  |
| public.export_audit_logs | 2200_21343_17_not_null | CHECK |  |  |
| public.export_audit_logs | 2200_21343_18_not_null | CHECK |  |  |
| public.export_audit_logs | 2200_21343_1_not_null | CHECK |  |  |
| public.export_audit_logs | 2200_21343_2_not_null | CHECK |  |  |
| public.export_audit_logs | 2200_21343_3_not_null | CHECK |  |  |
| public.export_audit_logs | 2200_21343_4_not_null | CHECK |  |  |
| public.export_audit_logs | 2200_21343_5_not_null | CHECK |  |  |
| public.export_audit_logs | 2200_21343_6_not_null | CHECK |  |  |
| public.export_audit_logs | export_audit_logs_action_check | CHECK |  | public.export_audit_logs.action |
| public.export_audit_logs | export_audit_logs_actor_id_fkey | FOREIGN KEY | actor_id | public.profiles.id |
| public.export_audit_logs | export_audit_logs_approval_status_check | CHECK |  | public.export_audit_logs.approval_status |
| public.export_audit_logs | export_audit_logs_approved_by_fkey | FOREIGN KEY | approved_by | public.profiles.id |
| public.export_audit_logs | export_audit_logs_pkey | PRIMARY KEY | id | public.export_audit_logs.id |
| public.export_requests | 2200_21357_10_not_null | CHECK |  |  |
| public.export_requests | 2200_21357_16_not_null | CHECK |  |  |
| public.export_requests | 2200_21357_17_not_null | CHECK |  |  |
| public.export_requests | 2200_21357_18_not_null | CHECK |  |  |
| public.export_requests | 2200_21357_19_not_null | CHECK |  |  |
| public.export_requests | 2200_21357_1_not_null | CHECK |  |  |
| public.export_requests | 2200_21357_2_not_null | CHECK |  |  |
| public.export_requests | 2200_21357_3_not_null | CHECK |  |  |
| public.export_requests | 2200_21357_4_not_null | CHECK |  |  |
| public.export_requests | 2200_21357_5_not_null | CHECK |  |  |
| public.export_requests | 2200_21357_6_not_null | CHECK |  |  |
| public.export_requests | export_requests_approved_by_fkey | FOREIGN KEY | approved_by | public.profiles.id |
| public.export_requests | export_requests_pkey | PRIMARY KEY | id | public.export_requests.id |
| public.export_requests | export_requests_requester_id_fkey | FOREIGN KEY | requester_id | public.profiles.id |
| public.export_requests | export_requests_status_check | CHECK |  | public.export_requests.status |
| public.feature_access_audit | 2200_21371_1_not_null | CHECK |  |  |
| public.feature_access_audit | 2200_21371_2_not_null | CHECK |  |  |
| public.feature_access_audit | 2200_21371_3_not_null | CHECK |  |  |
| public.feature_access_audit | 2200_21371_4_not_null | CHECK |  |  |
| public.feature_access_audit | 2200_21371_5_not_null | CHECK |  |  |
| public.feature_access_audit | 2200_21371_7_not_null | CHECK |  |  |
| public.feature_access_audit | 2200_21371_8_not_null | CHECK |  |  |
| public.feature_access_audit | 2200_21371_9_not_null | CHECK |  |  |
| public.feature_access_audit | feature_access_audit_pkey | PRIMARY KEY | id | public.feature_access_audit.id |
| public.feature_catalog | 2200_21381_10_not_null | CHECK |  |  |
| public.feature_catalog | 2200_21381_12_not_null | CHECK |  |  |
| public.feature_catalog | 2200_21381_13_not_null | CHECK |  |  |
| public.feature_catalog | 2200_21381_1_not_null | CHECK |  |  |
| public.feature_catalog | 2200_21381_2_not_null | CHECK |  |  |
| public.feature_catalog | 2200_21381_3_not_null | CHECK |  |  |
| public.feature_catalog | 2200_21381_4_not_null | CHECK |  |  |
| public.feature_catalog | 2200_21381_6_not_null | CHECK |  |  |
| public.feature_catalog | 2200_21381_8_not_null | CHECK |  |  |
| public.feature_catalog | 2200_21381_9_not_null | CHECK |  |  |
| public.feature_catalog | feature_catalog_feature_key_key | UNIQUE | feature_key | public.feature_catalog.feature_key |
| public.feature_catalog | feature_catalog_pkey | PRIMARY KEY | id | public.feature_catalog.id |
| public.feature_catalog | feature_catalog_readiness_status_check | CHECK |  | public.feature_catalog.readiness_status |
| public.feature_dependencies | 2200_21393_1_not_null | CHECK |  |  |
| public.feature_dependencies | 2200_21393_2_not_null | CHECK |  |  |
| public.feature_dependencies | 2200_21393_3_not_null | CHECK |  |  |
| public.feature_dependencies | 2200_21393_4_not_null | CHECK |  |  |
| public.feature_dependencies | 2200_21393_6_not_null | CHECK |  |  |
| public.feature_dependencies | feature_dependencies_dependency_type_check | CHECK |  | public.feature_dependencies.dependency_type |
| public.feature_dependencies | feature_dependencies_depends_on_feature_key_fkey | FOREIGN KEY | depends_on_feature_key | public.feature_catalog.feature_key |
| public.feature_dependencies | feature_dependencies_feature_key_depends_on_feature_key_dep_key | UNIQUE | depends_on_feature_key | public.feature_dependencies.feature_key |
| public.feature_dependencies | feature_dependencies_feature_key_depends_on_feature_key_dep_key | UNIQUE | feature_key | public.feature_dependencies.feature_key |
| public.feature_dependencies | feature_dependencies_feature_key_depends_on_feature_key_dep_key | UNIQUE | dependency_type | public.feature_dependencies.dependency_type |
| public.feature_dependencies | feature_dependencies_feature_key_depends_on_feature_key_dep_key | UNIQUE | depends_on_feature_key | public.feature_dependencies.dependency_type |
| public.feature_dependencies | feature_dependencies_feature_key_depends_on_feature_key_dep_key | UNIQUE | feature_key | public.feature_dependencies.dependency_type |
| public.feature_dependencies | feature_dependencies_feature_key_depends_on_feature_key_dep_key | UNIQUE | dependency_type | public.feature_dependencies.feature_key |
| public.feature_dependencies | feature_dependencies_feature_key_depends_on_feature_key_dep_key | UNIQUE | feature_key | public.feature_dependencies.depends_on_feature_key |
| public.feature_dependencies | feature_dependencies_feature_key_depends_on_feature_key_dep_key | UNIQUE | depends_on_feature_key | public.feature_dependencies.depends_on_feature_key |
| public.feature_dependencies | feature_dependencies_feature_key_depends_on_feature_key_dep_key | UNIQUE | dependency_type | public.feature_dependencies.depends_on_feature_key |
| public.feature_dependencies | feature_dependencies_feature_key_fkey | FOREIGN KEY | feature_key | public.feature_catalog.feature_key |
| public.feature_dependencies | feature_dependencies_pkey | PRIMARY KEY | id | public.feature_dependencies.id |
| public.feature_flags | 2200_21401_1_not_null | CHECK |  |  |
| public.feature_flags | 2200_21401_2_not_null | CHECK |  |  |
| public.feature_flags | feature_flags_pkey | PRIMARY KEY | key | public.feature_flags.key |
| public.feature_role_permissions | 2200_21407_1_not_null | CHECK |  |  |
| public.feature_role_permissions | 2200_21407_2_not_null | CHECK |  |  |
| public.feature_role_permissions | 2200_21407_3_not_null | CHECK |  |  |
| public.feature_role_permissions | 2200_21407_4_not_null | CHECK |  |  |
| public.feature_role_permissions | 2200_21407_5_not_null | CHECK |  |  |
| public.feature_role_permissions | feature_role_permissions_feature_key_fkey | FOREIGN KEY | feature_key | public.feature_catalog.feature_key |
| public.feature_role_permissions | feature_role_permissions_feature_key_role_permission_key_key | UNIQUE | role | public.feature_role_permissions.permission_key |
| public.feature_role_permissions | feature_role_permissions_feature_key_role_permission_key_key | UNIQUE | feature_key | public.feature_role_permissions.feature_key |
| public.feature_role_permissions | feature_role_permissions_feature_key_role_permission_key_key | UNIQUE | role | public.feature_role_permissions.feature_key |
| public.feature_role_permissions | feature_role_permissions_feature_key_role_permission_key_key | UNIQUE | permission_key | public.feature_role_permissions.feature_key |
| public.feature_role_permissions | feature_role_permissions_feature_key_role_permission_key_key | UNIQUE | feature_key | public.feature_role_permissions.role |
| public.feature_role_permissions | feature_role_permissions_feature_key_role_permission_key_key | UNIQUE | permission_key | public.feature_role_permissions.permission_key |
| public.feature_role_permissions | feature_role_permissions_feature_key_role_permission_key_key | UNIQUE | role | public.feature_role_permissions.role |
| public.feature_role_permissions | feature_role_permissions_feature_key_role_permission_key_key | UNIQUE | permission_key | public.feature_role_permissions.role |
| public.feature_role_permissions | feature_role_permissions_feature_key_role_permission_key_key | UNIQUE | feature_key | public.feature_role_permissions.permission_key |
| public.feature_role_permissions | feature_role_permissions_pkey | PRIMARY KEY | id | public.feature_role_permissions.id |
| public.group_audit_log | 2200_21414_1_not_null | CHECK |  |  |
| public.group_audit_log | 2200_21414_3_not_null | CHECK |  |  |
| public.group_audit_log | 2200_21414_4_not_null | CHECK |  |  |
| public.group_audit_log | 2200_21414_6_not_null | CHECK |  |  |
| public.group_audit_log | 2200_21414_7_not_null | CHECK |  |  |
| public.group_audit_log | 2200_21414_8_not_null | CHECK |  |  |
| public.group_audit_log | group_audit_log_group_id_fkey | FOREIGN KEY | group_id | public.groups.id |
| public.group_audit_log | group_audit_log_pkey | PRIMARY KEY | id | public.group_audit_log.id |
| public.group_campaigns | 2200_20366_1_not_null | CHECK |  |  |
| public.group_campaigns | 2200_20366_2_not_null | CHECK |  |  |
| public.group_campaigns | 2200_20366_3_not_null | CHECK |  |  |
| public.group_campaigns | 2200_20366_4_not_null | CHECK |  |  |
| public.group_campaigns | 2200_20366_7_not_null | CHECK |  |  |
| public.group_campaigns | group_campaigns_created_by_fkey | FOREIGN KEY | created_by | public.profiles.id |
| public.group_campaigns | group_campaigns_goal_amount_check | CHECK |  | public.group_campaigns.goal_amount |
| public.group_campaigns | group_campaigns_group_id_fkey | FOREIGN KEY | group_id | public.groups.id |
| public.group_campaigns | group_campaigns_pkey | PRIMARY KEY | id | public.group_campaigns.id |
| public.group_campaigns | group_campaigns_reviewed_by_fkey | FOREIGN KEY | reviewed_by | public.profiles.id |
| public.group_comments | 2200_21424_1_not_null | CHECK |  |  |
| public.group_comments | 2200_21424_2_not_null | CHECK |  |  |
| public.group_comments | 2200_21424_3_not_null | CHECK |  |  |
| public.group_comments | 2200_21424_4_not_null | CHECK |  |  |
| public.group_comments | 2200_21424_5_not_null | CHECK |  |  |
| public.group_comments | 2200_21424_7_not_null | CHECK |  |  |
| public.group_comments | group_comments_author_id_fkey | FOREIGN KEY | author_id | public.profiles.id |
| public.group_comments | group_comments_content_check | CHECK |  | public.group_comments.content |
| public.group_comments | group_comments_pkey | PRIMARY KEY | id | public.group_comments.id |
| public.group_comments | group_comments_post_id_fkey | FOREIGN KEY | post_id | public.group_posts.id |
| public.group_document_pins | 2200_21433_1_not_null | CHECK |  |  |
| public.group_document_pins | 2200_21433_2_not_null | CHECK |  |  |
| public.group_document_pins | 2200_21433_4_not_null | CHECK |  |  |
| public.group_document_pins | group_document_pins_document_id_fkey | FOREIGN KEY | document_id | public.group_documents.id |
| public.group_document_pins | group_document_pins_group_id_fkey | FOREIGN KEY | group_id | public.groups.id |
| public.group_document_pins | group_document_pins_pinned_by_fkey | FOREIGN KEY | pinned_by | public.profiles.id |
| public.group_document_pins | group_document_pins_pkey | PRIMARY KEY | document_id | public.group_document_pins.document_id |
| public.group_document_pins | group_document_pins_pkey | PRIMARY KEY | group_id | public.group_document_pins.document_id |
| public.group_document_pins | group_document_pins_pkey | PRIMARY KEY | document_id | public.group_document_pins.group_id |
| public.group_document_pins | group_document_pins_pkey | PRIMARY KEY | group_id | public.group_document_pins.group_id |
| public.group_documents | 2200_21437_1_not_null | CHECK |  |  |
| public.group_documents | 2200_21437_2_not_null | CHECK |  |  |
| public.group_documents | 2200_21437_3_not_null | CHECK |  |  |
| public.group_documents | 2200_21437_4_not_null | CHECK |  |  |
| public.group_documents | 2200_21437_7_not_null | CHECK |  |  |
| public.group_documents | 2200_21437_8_not_null | CHECK |  |  |
| public.group_documents | group_documents_created_by_fkey | FOREIGN KEY | created_by | public.profiles.id |
| public.group_documents | group_documents_group_id_fkey | FOREIGN KEY | group_id | public.groups.id |
| public.group_documents | group_documents_pkey | PRIMARY KEY | id | public.group_documents.id |
| public.group_documents | group_documents_url_http | CHECK |  | public.group_documents.url |
| public.group_invitations | 2200_21446_1_not_null | CHECK |  |  |
| public.group_invitations | 2200_21446_2_not_null | CHECK |  |  |
| public.group_invitations | 2200_21446_3_not_null | CHECK |  |  |
| public.group_invitations | 2200_21446_6_not_null | CHECK |  |  |
| public.group_invitations | 2200_21446_7_not_null | CHECK |  |  |
| public.group_invitations | 2200_21446_8_not_null | CHECK |  |  |
| public.group_invitations | group_invitations_group_id_fkey | FOREIGN KEY | group_id | public.groups.id |
| public.group_invitations | group_invitations_invitee_id_fkey | FOREIGN KEY | invitee_id |  |
| public.group_invitations | group_invitations_inviter_id_fkey | FOREIGN KEY | inviter_id |  |
| public.group_invitations | group_invitations_pkey | PRIMARY KEY | id | public.group_invitations.id |
| public.group_invitations | group_invitations_status_check | CHECK |  | public.group_invitations.status |
| public.group_invitations | invitee_required | CHECK |  | public.group_invitations.invitee_email |
| public.group_invitations | invitee_required | CHECK |  | public.group_invitations.invitee_id |
| public.group_members | 2200_21458_1_not_null | CHECK |  |  |
| public.group_members | 2200_21458_2_not_null | CHECK |  |  |
| public.group_members | 2200_21458_3_not_null | CHECK |  |  |
| public.group_members | 2200_21458_7_not_null | CHECK |  |  |
| public.group_members | group_members_group_id_fkey | FOREIGN KEY | group_id | public.groups.id |
| public.group_members | group_members_pkey | PRIMARY KEY | group_id | public.group_members.user_id |
| public.group_members | group_members_pkey | PRIMARY KEY | user_id | public.group_members.group_id |
| public.group_members | group_members_pkey | PRIMARY KEY | group_id | public.group_members.group_id |
| public.group_members | group_members_pkey | PRIMARY KEY | user_id | public.group_members.user_id |
| public.group_members | group_members_role_check | CHECK |  | public.group_members.role |
| public.group_members | group_members_status_check | CHECK |  | public.group_members.status |
| public.group_members | group_members_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.group_membership_audit | 2200_21470_1_not_null | CHECK |  |  |
| public.group_membership_audit | 2200_21470_2_not_null | CHECK |  |  |
| public.group_membership_audit | 2200_21470_3_not_null | CHECK |  |  |
| public.group_membership_audit | 2200_21470_4_not_null | CHECK |  |  |
| public.group_membership_audit | 2200_21470_5_not_null | CHECK |  |  |
| public.group_membership_audit | 2200_21470_8_not_null | CHECK |  |  |
| public.group_membership_audit | fk_group_membership_audit_group_id | FOREIGN KEY | group_id | public.groups.id |
| public.group_membership_audit | group_membership_audit_pkey | PRIMARY KEY | id | public.group_membership_audit.id |
| public.group_memberships | 2200_21477_1_not_null | CHECK |  |  |
| public.group_memberships | 2200_21477_2_not_null | CHECK |  |  |
| public.group_memberships | 2200_21477_3_not_null | CHECK |  |  |
| public.group_memberships | 2200_21477_4_not_null | CHECK |  |  |
| public.group_memberships | 2200_21477_5_not_null | CHECK |  |  |
| public.group_memberships | 2200_21477_6_not_null | CHECK |  |  |
| public.group_memberships | group_memberships_group_id_fkey | FOREIGN KEY | group_id | public.groups.id |
| public.group_memberships | group_memberships_group_id_user_id_key | UNIQUE | user_id | public.group_memberships.group_id |
| public.group_memberships | group_memberships_group_id_user_id_key | UNIQUE | group_id | public.group_memberships.group_id |
| public.group_memberships | group_memberships_group_id_user_id_key | UNIQUE | group_id | public.group_memberships.user_id |
| public.group_memberships | group_memberships_group_id_user_id_key | UNIQUE | user_id | public.group_memberships.user_id |
| public.group_memberships | group_memberships_pkey | PRIMARY KEY | id | public.group_memberships.id |
| public.group_memberships | group_memberships_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.group_poll_options | 2200_21512_1_not_null | CHECK |  |  |
| public.group_poll_options | 2200_21512_2_not_null | CHECK |  |  |
| public.group_poll_options | 2200_21512_3_not_null | CHECK |  |  |
| public.group_poll_options | 2200_21512_4_not_null | CHECK |  |  |
| public.group_poll_options | 2200_21512_5_not_null | CHECK |  |  |
| public.group_poll_options | group_poll_options_pkey | PRIMARY KEY | id | public.group_poll_options.id |
| public.group_poll_options | group_poll_options_poll_id_fkey | FOREIGN KEY | poll_id | public.group_polls.id |
| public.group_poll_votes | 2200_21521_1_not_null | CHECK |  |  |
| public.group_poll_votes | 2200_21521_2_not_null | CHECK |  |  |
| public.group_poll_votes | 2200_21521_3_not_null | CHECK |  |  |
| public.group_poll_votes | 2200_21521_4_not_null | CHECK |  |  |
| public.group_poll_votes | 2200_21521_5_not_null | CHECK |  |  |
| public.group_poll_votes | 2200_21521_6_not_null | CHECK |  |  |
| public.group_poll_votes | group_poll_votes_option_id_fkey | FOREIGN KEY | option_id | public.group_poll_options.id |
| public.group_poll_votes | group_poll_votes_pkey | PRIMARY KEY | id | public.group_poll_votes.id |
| public.group_poll_votes | group_poll_votes_poll_id_fkey | FOREIGN KEY | poll_id | public.group_polls.id |
| public.group_poll_votes | group_poll_votes_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.group_poll_votes | group_poll_votes_voter_id_fkey | FOREIGN KEY | voter_id | public.profiles.id |
| public.group_poll_votes | uq_group_poll_votes_one_per_user | UNIQUE | poll_id | public.group_poll_votes.user_id |
| public.group_poll_votes | uq_group_poll_votes_one_per_user | UNIQUE | user_id | public.group_poll_votes.user_id |
| public.group_poll_votes | uq_group_poll_votes_one_per_user | UNIQUE | poll_id | public.group_poll_votes.poll_id |
| public.group_poll_votes | uq_group_poll_votes_one_per_user | UNIQUE | user_id | public.group_poll_votes.poll_id |
| public.group_polls | 2200_21527_1_not_null | CHECK |  |  |
| public.group_polls | 2200_21527_2_not_null | CHECK |  |  |
| public.group_polls | 2200_21527_3_not_null | CHECK |  |  |
| public.group_polls | 2200_21527_5_not_null | CHECK |  |  |
| public.group_polls | 2200_21527_7_not_null | CHECK |  |  |
| public.group_polls | 2200_21527_8_not_null | CHECK |  |  |
| public.group_polls | group_polls_created_by_fkey | FOREIGN KEY | created_by | public.profiles.id |
| public.group_polls | group_polls_group_id_fkey | FOREIGN KEY | group_id | public.groups.id |
| public.group_polls | group_polls_pkey | PRIMARY KEY | id | public.group_polls.id |
| public.group_polls | group_polls_status_check | CHECK |  | public.group_polls.status |
| public.group_post_reactions | 2200_21539_1_not_null | CHECK |  |  |
| public.group_post_reactions | 2200_21539_2_not_null | CHECK |  |  |
| public.group_post_reactions | 2200_21539_3_not_null | CHECK |  |  |
| public.group_post_reactions | 2200_21539_4_not_null | CHECK |  |  |
| public.group_post_reactions | group_post_reactions_pkey | PRIMARY KEY | id | public.group_post_reactions.id |
| public.group_post_reactions | group_post_reactions_post_id_fkey | FOREIGN KEY | post_id | public.group_posts.id |
| public.group_post_reactions | group_post_reactions_post_id_user_id_reaction_key | UNIQUE | reaction | public.group_post_reactions.post_id |
| public.group_post_reactions | group_post_reactions_post_id_user_id_reaction_key | UNIQUE | reaction | public.group_post_reactions.user_id |
| public.group_post_reactions | group_post_reactions_post_id_user_id_reaction_key | UNIQUE | user_id | public.group_post_reactions.user_id |
| public.group_post_reactions | group_post_reactions_post_id_user_id_reaction_key | UNIQUE | post_id | public.group_post_reactions.user_id |
| public.group_post_reactions | group_post_reactions_post_id_user_id_reaction_key | UNIQUE | reaction | public.group_post_reactions.reaction |
| public.group_post_reactions | group_post_reactions_post_id_user_id_reaction_key | UNIQUE | user_id | public.group_post_reactions.reaction |
| public.group_post_reactions | group_post_reactions_post_id_user_id_reaction_key | UNIQUE | post_id | public.group_post_reactions.post_id |
| public.group_post_reactions | group_post_reactions_post_id_user_id_reaction_key | UNIQUE | post_id | public.group_post_reactions.reaction |
| public.group_post_reactions | group_post_reactions_post_id_user_id_reaction_key | UNIQUE | user_id | public.group_post_reactions.post_id |
| public.group_post_reactions | group_post_reactions_reaction_check | CHECK |  | public.group_post_reactions.reaction |
| public.group_post_reactions | group_post_reactions_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.group_post_reports_archived | 2200_21547_1_not_null | CHECK |  |  |
| public.group_post_reports_archived | 2200_21547_2_not_null | CHECK |  |  |
| public.group_post_reports_archived | 2200_21547_3_not_null | CHECK |  |  |
| public.group_post_reports_archived | 2200_21547_5_not_null | CHECK |  |  |
| public.group_post_reports_archived | 2200_21547_6_not_null | CHECK |  |  |
| public.group_post_reports_archived | group_post_reports_pkey | PRIMARY KEY | id | public.group_post_reports_archived.id |
| public.group_post_reports_archived | group_post_reports_post_id_fkey | FOREIGN KEY | post_id | public.group_posts.id |
| public.group_post_reports_archived | group_post_reports_reporter_id_fkey | FOREIGN KEY | reporter_id | public.profiles.id |
| public.group_posts | 2200_21555_12_not_null | CHECK |  |  |
| public.group_posts | 2200_21555_1_not_null | CHECK |  |  |
| public.group_posts | 2200_21555_2_not_null | CHECK |  |  |
| public.group_posts | 2200_21555_3_not_null | CHECK |  |  |
| public.group_posts | 2200_21555_5_not_null | CHECK |  |  |
| public.group_posts | group_posts_content_check | CHECK |  | public.group_posts.content |
| public.group_posts | group_posts_group_id_fkey | FOREIGN KEY | group_id | public.groups.id |
| public.group_posts | group_posts_parent_post_id_fkey | FOREIGN KEY | parent_post_id | public.group_posts.id |
| public.group_posts | group_posts_pkey | PRIMARY KEY | id | public.group_posts.id |
| public.group_posts | group_posts_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.group_rate_limits | 2200_21567_1_not_null | CHECK |  |  |
| public.group_rate_limits | 2200_21567_2_not_null | CHECK |  |  |
| public.group_rate_limits | 2200_21567_3_not_null | CHECK |  |  |
| public.group_rate_limits | 2200_21567_4_not_null | CHECK |  |  |
| public.group_rate_limits | 2200_21567_5_not_null | CHECK |  |  |
| public.group_rate_limits | group_rate_limits_pkey | PRIMARY KEY | id | public.group_rate_limits.id |
| public.group_rate_limits | group_rate_limits_user_id_action_type_window_start_key | UNIQUE | window_start | public.group_rate_limits.user_id |
| public.group_rate_limits | group_rate_limits_user_id_action_type_window_start_key | UNIQUE | action_type | public.group_rate_limits.action_type |
| public.group_rate_limits | group_rate_limits_user_id_action_type_window_start_key | UNIQUE | window_start | public.group_rate_limits.action_type |
| public.group_rate_limits | group_rate_limits_user_id_action_type_window_start_key | UNIQUE | user_id | public.group_rate_limits.user_id |
| public.group_rate_limits | group_rate_limits_user_id_action_type_window_start_key | UNIQUE | action_type | public.group_rate_limits.user_id |
| public.group_rate_limits | group_rate_limits_user_id_action_type_window_start_key | UNIQUE | user_id | public.group_rate_limits.window_start |
| public.group_rate_limits | group_rate_limits_user_id_action_type_window_start_key | UNIQUE | action_type | public.group_rate_limits.window_start |
| public.group_rate_limits | group_rate_limits_user_id_action_type_window_start_key | UNIQUE | window_start | public.group_rate_limits.window_start |
| public.group_rate_limits | group_rate_limits_user_id_action_type_window_start_key | UNIQUE | user_id | public.group_rate_limits.action_type |
| public.group_resources | 2200_21575_1_not_null | CHECK |  |  |
| public.group_resources | 2200_21575_2_not_null | CHECK |  |  |
| public.group_resources | 2200_21575_3_not_null | CHECK |  |  |
| public.group_resources | 2200_21575_4_not_null | CHECK |  |  |
| public.group_resources | 2200_21575_6_not_null | CHECK |  |  |
| public.group_resources | group_resources_group_id_fkey | FOREIGN KEY | group_id | public.groups.id |
| public.group_resources | group_resources_pkey | PRIMARY KEY | id | public.group_resources.id |
| public.group_resources | group_resources_resource_type_check | CHECK |  | public.group_resources.resource_type |
| public.group_resources | group_resources_uploaded_by_fkey | FOREIGN KEY | uploaded_by | public.profiles.id |
| public.groups | 2200_21487_11_not_null | CHECK |  |  |
| public.groups | 2200_21487_12_not_null | CHECK |  |  |
| public.groups | 2200_21487_18_not_null | CHECK |  |  |
| public.groups | 2200_21487_19_not_null | CHECK |  |  |
| public.groups | 2200_21487_1_not_null | CHECK |  |  |
| public.groups | 2200_21487_23_not_null | CHECK |  |  |
| public.groups | 2200_21487_29_not_null | CHECK |  |  |
| public.groups | 2200_21487_2_not_null | CHECK |  |  |
| public.groups | 2200_21487_7_not_null | CHECK |  |  |
| public.groups | groups_approved_by_fkey | FOREIGN KEY | approved_by | public.profiles.id |
| public.groups | groups_category_check | CHECK |  | public.groups.category |
| public.groups | groups_created_by_fkey | FOREIGN KEY | created_by | public.profiles.id |
| public.groups | groups_pkey | PRIMARY KEY | id | public.groups.id |
| public.groups | groups_reviewed_by_fkey | FOREIGN KEY | reviewed_by | public.profiles.id |
| public.groups | groups_visibility_consistency | CHECK |  | public.groups.is_private |
| public.groups | groups_visibility_consistency | CHECK |  | public.groups.visibility |
| public.import_batch_rows | 2200_21589_10_not_null | CHECK |  |  |
| public.import_batch_rows | 2200_21589_1_not_null | CHECK |  |  |
| public.import_batch_rows | 2200_21589_4_not_null | CHECK |  |  |
| public.import_batch_rows | 2200_21589_5_not_null | CHECK |  |  |
| public.import_batch_rows | 2200_21589_6_not_null | CHECK |  |  |
| public.import_batch_rows | import_batch_rows_batch_id_fkey | FOREIGN KEY | batch_id | public.import_batches.id |
| public.import_batch_rows | import_batch_rows_pkey | PRIMARY KEY | id | public.import_batch_rows.id |
| public.import_batch_rows | import_batch_rows_status_check | CHECK |  | public.import_batch_rows.status |
| public.import_batches | 2200_21599_1_not_null | CHECK |  |  |
| public.import_batches | 2200_21599_3_not_null | CHECK |  |  |
| public.import_batches | 2200_21599_5_not_null | CHECK |  |  |
| public.import_batches | 2200_21599_6_not_null | CHECK |  |  |
| public.import_batches | 2200_21599_7_not_null | CHECK |  |  |
| public.import_batches | 2200_21599_8_not_null | CHECK |  |  |
| public.import_batches | import_batches_csv_import_history_id_fkey | FOREIGN KEY | csv_import_history_id | public.csv_import_history.id |
| public.import_batches | import_batches_pkey | PRIMARY KEY | id | public.import_batches.id |
| public.import_batches | import_batches_status_check | CHECK |  | public.import_batches.status |
| public.ip_rate_limits | 2200_21610_1_not_null | CHECK |  |  |
| public.ip_rate_limits | 2200_21610_2_not_null | CHECK |  |  |
| public.ip_rate_limits | 2200_21610_3_not_null | CHECK |  |  |
| public.ip_rate_limits | 2200_21610_4_not_null | CHECK |  |  |
| public.ip_rate_limits | ip_rate_limits_pkey | PRIMARY KEY | endpoint | public.ip_rate_limits.ip_address |
| public.ip_rate_limits | ip_rate_limits_pkey | PRIMARY KEY | window_start | public.ip_rate_limits.ip_address |
| public.ip_rate_limits | ip_rate_limits_pkey | PRIMARY KEY | ip_address | public.ip_rate_limits.window_start |
| public.ip_rate_limits | ip_rate_limits_pkey | PRIMARY KEY | endpoint | public.ip_rate_limits.window_start |
| public.ip_rate_limits | ip_rate_limits_pkey | PRIMARY KEY | window_start | public.ip_rate_limits.window_start |
| public.ip_rate_limits | ip_rate_limits_pkey | PRIMARY KEY | ip_address | public.ip_rate_limits.ip_address |
| public.ip_rate_limits | ip_rate_limits_pkey | PRIMARY KEY | window_start | public.ip_rate_limits.endpoint |
| public.ip_rate_limits | ip_rate_limits_pkey | PRIMARY KEY | endpoint | public.ip_rate_limits.endpoint |
| public.ip_rate_limits | ip_rate_limits_pkey | PRIMARY KEY | ip_address | public.ip_rate_limits.endpoint |
| public.job_alert_matches | 2200_21617_1_not_null | CHECK |  |  |
| public.job_alert_matches | 2200_21617_2_not_null | CHECK |  |  |
| public.job_alert_matches | 2200_21617_3_not_null | CHECK |  |  |
| public.job_alert_matches | 2200_21617_4_not_null | CHECK |  |  |
| public.job_alert_matches | job_alert_matches_alert_id_fkey | FOREIGN KEY | alert_id | public.job_alerts.id |
| public.job_alert_matches | job_alert_matches_job_id_fkey | FOREIGN KEY | job_id | public.jobs.id |
| public.job_alert_matches | job_alert_matches_match_score_check | CHECK |  | public.job_alert_matches.match_score |
| public.job_alert_matches | job_alert_matches_pkey | PRIMARY KEY | id | public.job_alert_matches.id |
| public.job_alerts | 2200_20586_10_not_null | CHECK |  |  |
| public.job_alerts | 2200_20586_11_not_null | CHECK |  |  |
| public.job_alerts | 2200_20586_12_not_null | CHECK |  |  |
| public.job_alerts | 2200_20586_1_not_null | CHECK |  |  |
| public.job_alerts | 2200_20586_2_not_null | CHECK |  |  |
| public.job_alerts | 2200_20586_3_not_null | CHECK |  |  |
| public.job_alerts | job_alerts_alert_name_length | CHECK |  | public.job_alerts.alert_name |
| public.job_alerts | job_alerts_frequency_check | CHECK |  | public.job_alerts.frequency |
| public.job_alerts | job_alerts_job_type_check | CHECK |  | public.job_alerts.job_type |
| public.job_alerts | job_alerts_keywords_length | CHECK |  | public.job_alerts.keywords |
| public.job_alerts | job_alerts_pkey | PRIMARY KEY | id | public.job_alerts.id |
| public.job_alerts | job_alerts_salary_min_le_max | CHECK |  | public.job_alerts.max_salary |
| public.job_alerts | job_alerts_salary_min_le_max | CHECK |  | public.job_alerts.min_salary |
| public.job_alerts | job_alerts_user_alert_name_key | UNIQUE | user_id | public.job_alerts.alert_name |
| public.job_alerts | job_alerts_user_alert_name_key | UNIQUE | alert_name | public.job_alerts.alert_name |
| public.job_alerts | job_alerts_user_alert_name_key | UNIQUE | alert_name | public.job_alerts.user_id |
| public.job_alerts | job_alerts_user_alert_name_key | UNIQUE | user_id | public.job_alerts.user_id |
| public.job_alerts | job_alerts_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.job_application_audit | 2200_21625_12_not_null | CHECK |  |  |
| public.job_application_audit | 2200_21625_1_not_null | CHECK |  |  |
| public.job_application_audit | 2200_21625_2_not_null | CHECK |  |  |
| public.job_application_audit | 2200_21625_3_not_null | CHECK |  |  |
| public.job_application_audit | 2200_21625_4_not_null | CHECK |  |  |
| public.job_application_audit | 2200_21625_5_not_null | CHECK |  |  |
| public.job_application_audit | 2200_21625_6_not_null | CHECK |  |  |
| public.job_application_audit | 2200_21625_7_not_null | CHECK |  |  |
| public.job_application_audit | 2200_21625_9_not_null | CHECK |  |  |
| public.job_application_audit | job_application_audit_application_id_fkey | FOREIGN KEY | application_id | public.job_applications.id |
| public.job_application_audit | job_application_audit_job_id_fkey | FOREIGN KEY | job_id | public.jobs.id |
| public.job_application_audit | job_application_audit_pkey | PRIMARY KEY | id | public.job_application_audit.id |
| public.job_applications | 2200_20091_1_not_null | CHECK |  |  |
| public.job_applications | 2200_20091_39_not_null | CHECK |  |  |
| public.job_applications | job_applications_applicant_id_fkey | FOREIGN KEY | applicant_id | public.profiles.id |
| public.job_applications | job_applications_employer_rating_check | CHECK |  | public.job_applications.employer_rating |
| public.job_applications | job_applications_job_id_applicant_id_key | UNIQUE | job_id | public.job_applications.applicant_id |
| public.job_applications | job_applications_job_id_applicant_id_key | UNIQUE | applicant_id | public.job_applications.applicant_id |
| public.job_applications | job_applications_job_id_applicant_id_key | UNIQUE | job_id | public.job_applications.job_id |
| public.job_applications | job_applications_job_id_applicant_id_key | UNIQUE | applicant_id | public.job_applications.job_id |
| public.job_applications | job_applications_job_id_fkey | FOREIGN KEY | job_id | public.jobs.id |
| public.job_applications | job_applications_offer_response_status_check | CHECK |  | public.job_applications.offer_response_status |
| public.job_applications | job_applications_pkey | PRIMARY KEY | id | public.job_applications.id |
| public.job_applications | job_applications_placement_drive_id_fkey | FOREIGN KEY | placement_drive_id | public.placement_drives.id |
| public.job_applications | job_applications_placement_status_check | CHECK |  | public.job_applications.placement_status |
| public.job_applications | job_applications_status_changed_by_fkey | FOREIGN KEY | status_changed_by | public.profiles.id |
| public.job_applications | job_applications_status_chk | CHECK |  | public.job_applications.status |
| public.job_applications | uq_job_applications_applicant_job | UNIQUE | applicant_id | public.job_applications.applicant_id |
| public.job_applications | uq_job_applications_applicant_job | UNIQUE | job_id | public.job_applications.job_id |
| public.job_applications | uq_job_applications_applicant_job | UNIQUE | applicant_id | public.job_applications.job_id |
| public.job_applications | uq_job_applications_applicant_job | UNIQUE | job_id | public.job_applications.applicant_id |
| public.job_bookmarks | 2200_21633_1_not_null | CHECK |  |  |
| public.job_bookmarks | 2200_21633_2_not_null | CHECK |  |  |
| public.job_bookmarks | 2200_21633_3_not_null | CHECK |  |  |
| public.job_bookmarks | 2200_21633_4_not_null | CHECK |  |  |
| public.job_bookmarks | job_bookmarks_job_id_fkey | FOREIGN KEY | job_id | public.jobs.id |
| public.job_bookmarks | job_bookmarks_job_id_user_id_key | UNIQUE | user_id | public.job_bookmarks.job_id |
| public.job_bookmarks | job_bookmarks_job_id_user_id_key | UNIQUE | job_id | public.job_bookmarks.user_id |
| public.job_bookmarks | job_bookmarks_job_id_user_id_key | UNIQUE | user_id | public.job_bookmarks.user_id |
| public.job_bookmarks | job_bookmarks_job_id_user_id_key | UNIQUE | job_id | public.job_bookmarks.job_id |
| public.job_bookmarks | job_bookmarks_pkey | PRIMARY KEY | id | public.job_bookmarks.id |
| public.job_bookmarks | job_bookmarks_user_id_fkey | FOREIGN KEY | user_id |  |
| public.job_offer_responses | 2200_21638_1_not_null | CHECK |  |  |
| public.job_offer_responses | 2200_21638_2_not_null | CHECK |  |  |
| public.job_offer_responses | 2200_21638_3_not_null | CHECK |  |  |
| public.job_offer_responses | job_offer_responses_application_id_fkey | FOREIGN KEY | application_id | public.job_applications.id |
| public.job_offer_responses | job_offer_responses_pkey | PRIMARY KEY | id | public.job_offer_responses.id |
| public.job_offer_responses | job_offer_responses_response_status_check | CHECK |  | public.job_offer_responses.response_status |
| public.job_portal_audit_log | 2200_21648_10_not_null | CHECK |  |  |
| public.job_portal_audit_log | 2200_21648_1_not_null | CHECK |  |  |
| public.job_portal_audit_log | 2200_21648_2_not_null | CHECK |  |  |
| public.job_portal_audit_log | 2200_21648_3_not_null | CHECK |  |  |
| public.job_portal_audit_log | 2200_21648_4_not_null | CHECK |  |  |
| public.job_portal_audit_log | 2200_21648_8_not_null | CHECK |  |  |
| public.job_portal_audit_log | 2200_21648_9_not_null | CHECK |  |  |
| public.job_portal_audit_log | job_portal_audit_log_action_check | CHECK |  | public.job_portal_audit_log.action |
| public.job_portal_audit_log | job_portal_audit_log_pkey | PRIMARY KEY | id | public.job_portal_audit_log.id |
| public.job_portal_config | 2200_21658_1_not_null | CHECK |  |  |
| public.job_portal_config | 2200_21658_2_not_null | CHECK |  |  |
| public.job_portal_config | 2200_21658_3_not_null | CHECK |  |  |
| public.job_portal_config | 2200_21658_5_not_null | CHECK |  |  |
| public.job_portal_config | 2200_21658_6_not_null | CHECK |  |  |
| public.job_portal_config | 2200_21658_7_not_null | CHECK |  |  |
| public.job_portal_config | job_portal_config_key_key | UNIQUE | key | public.job_portal_config.key |
| public.job_portal_config | job_portal_config_pkey | PRIMARY KEY | id | public.job_portal_config.id |
| public.jobs | 2200_19439_12_not_null | CHECK |  |  |
| public.jobs | 2200_19439_1_not_null | CHECK |  |  |
| public.jobs | 2200_19439_28_not_null | CHECK |  |  |
| public.jobs | 2200_19439_2_not_null | CHECK |  |  |
| public.jobs | 2200_19439_31_not_null | CHECK |  |  |
| public.jobs | 2200_19439_4_not_null | CHECK |  |  |
| public.jobs | 2200_19439_52_not_null | CHECK |  |  |
| public.jobs | 2200_19439_54_not_null | CHECK |  |  |
| public.jobs | 2200_19439_62_not_null | CHECK |  |  |
| public.jobs | chk_jobs_can_open | CHECK |  | public.jobs.job_type |
| public.jobs | chk_jobs_can_open | CHECK |  | public.jobs.location |
| public.jobs | chk_jobs_can_open | CHECK |  | public.jobs.title |
| public.jobs | chk_jobs_can_open | CHECK |  | public.jobs.contact_email |
| public.jobs | chk_jobs_can_open | CHECK |  | public.jobs.status |
| public.jobs | chk_jobs_can_open | CHECK |  | public.jobs.application_url |
| public.jobs | chk_jobs_can_open | CHECK |  | public.jobs.description |
| public.jobs | chk_jobs_ready_when_active | CHECK |  | public.jobs.application_deadline |
| public.jobs | chk_jobs_ready_when_active | CHECK |  | public.jobs.title |
| public.jobs | chk_jobs_ready_when_active | CHECK |  | public.jobs.external_url |
| public.jobs | chk_jobs_ready_when_active | CHECK |  | public.jobs.job_type |
| public.jobs | chk_jobs_ready_when_active | CHECK |  | public.jobs.location |
| public.jobs | chk_jobs_ready_when_active | CHECK |  | public.jobs.status |
| public.jobs | chk_jobs_ready_when_active | CHECK |  | public.jobs.description |
| public.jobs | chk_jobs_ready_when_active | CHECK |  | public.jobs.contact_email |
| public.jobs | chk_jobs_ready_when_active | CHECK |  | public.jobs.apply_url |
| public.jobs | chk_jobs_ready_when_active | CHECK |  | public.jobs.application_url |
| public.jobs | fk_jobs_company_id | FOREIGN KEY | company_id | public.companies.id |
| public.jobs | jobs_application_management_origin_chk | CHECK |  | public.jobs.application_management_enabled |
| public.jobs | jobs_application_management_origin_chk | CHECK |  | public.jobs.job_origin |
| public.jobs | jobs_application_url_check | CHECK |  | public.jobs.application_url |
| public.jobs | jobs_application_url_valid | CHECK |  | public.jobs.application_url |
| public.jobs | jobs_archived_by_fkey | FOREIGN KEY | archived_by | public.profiles.id |
| public.jobs | jobs_company_name_max_23 | CHECK |  | public.jobs.company_name |
| public.jobs | jobs_contact_email_format | CHECK |  | public.jobs.contact_email |
| public.jobs | jobs_contact_phone_format | CHECK |  | public.jobs.contact_phone |
| public.jobs | jobs_employer_owner_id_fkey | FOREIGN KEY | employer_owner_id | public.profiles.id |
| public.jobs | jobs_experience_level_enum | CHECK |  | public.jobs.experience_level |
| public.jobs | jobs_external_target_at_most_one | CHECK |  | public.jobs.external_url |
| public.jobs | jobs_external_target_at_most_one | CHECK |  | public.jobs.apply_url |
| public.jobs | jobs_external_target_at_most_one | CHECK |  | public.jobs.application_url |
| public.jobs | jobs_job_origin_chk | CHECK |  | public.jobs.job_origin |
| public.jobs | jobs_job_type_enum | CHECK |  | public.jobs.job_type |
| public.jobs | jobs_pkey | PRIMARY KEY | id | public.jobs.id |
| public.jobs | jobs_placement_drive_id_fkey | FOREIGN KEY | placement_drive_id | public.placement_drives.id |
| public.jobs | jobs_placement_status_check | CHECK |  | public.jobs.placement_status |
| public.jobs | jobs_placement_visibility_check | CHECK |  | public.jobs.placement_visibility |
| public.jobs | jobs_posted_by_fkey | FOREIGN KEY | posted_by | public.profiles.id |
| public.jobs | jobs_reviewed_by_fkey | FOREIGN KEY | reviewed_by | public.profiles.id |
| public.jobs | jobs_salary_max_positive | CHECK |  | public.jobs.salary_max |
| public.jobs | jobs_salary_min_le_max | CHECK |  | public.jobs.salary_min |
| public.jobs | jobs_salary_min_le_max | CHECK |  | public.jobs.salary_max |
| public.jobs | jobs_salary_min_positive | CHECK |  | public.jobs.salary_min |
| public.jobs | jobs_shared_by_profile_id_fkey | FOREIGN KEY | shared_by_profile_id | public.profiles.id |
| public.jobs | jobs_status_check | CHECK |  | public.jobs.status |
| public.jobs | jobs_title_max_200 | CHECK |  | public.jobs.title |
| public.jobs | jobs_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.jobs | valid_status | CHECK |  | public.jobs.is_active |
| public.mentee_profiles | 2200_21672_15_not_null | CHECK |  |  |
| public.mentee_profiles | 2200_21672_1_not_null | CHECK |  |  |
| public.mentee_profiles | 2200_21672_2_not_null | CHECK |  |  |
| public.mentee_profiles | mentee_profiles_pkey | PRIMARY KEY | id | public.mentee_profiles.id |
| public.mentee_profiles | mentee_profiles_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.mentee_profiles | user_id_unique_mentee_profile | UNIQUE | user_id | public.mentee_profiles.user_id |
| public.mentees | 2200_21681_1_not_null | CHECK |  |  |
| public.mentees | mentees_pkey | PRIMARY KEY | id | public.mentees.id |
| public.mentees | mentees_status_check | CHECK |  | public.mentees.status |
| public.mentees | mentees_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.mentor_availability | 2200_21691_1_not_null | CHECK |  |  |
| public.mentor_availability | 2200_21691_3_not_null | CHECK |  |  |
| public.mentor_availability | 2200_21691_4_not_null | CHECK |  |  |
| public.mentor_availability | 2200_21691_5_not_null | CHECK |  |  |
| public.mentor_availability | fk_mentor_availability_mentor_id | FOREIGN KEY | mentor_id | public.profiles.id |
| public.mentor_availability | mentor_availability_mentor_id_fkey | FOREIGN KEY | mentor_id | public.mentors.id |
| public.mentor_availability | mentor_availability_pkey | PRIMARY KEY | id | public.mentor_availability.id |
| public.mentor_availability | time_range_check | CHECK |  | public.mentor_availability.start_time |
| public.mentor_availability | time_range_check | CHECK |  | public.mentor_availability.end_time |
| public.mentor_calendar_auth | 2200_21699_1_not_null | CHECK |  |  |
| public.mentor_calendar_auth | 2200_21699_2_not_null | CHECK |  |  |
| public.mentor_calendar_auth | 2200_21699_3_not_null | CHECK |  |  |
| public.mentor_calendar_auth | 2200_21699_4_not_null | CHECK |  |  |
| public.mentor_calendar_auth | 2200_21699_5_not_null | CHECK |  |  |
| public.mentor_calendar_auth | 2200_21699_6_not_null | CHECK |  |  |
| public.mentor_calendar_auth | mentor_calendar_auth_calendar_sync_provider_check | CHECK |  | public.mentor_calendar_auth.calendar_sync_provider |
| public.mentor_calendar_auth | mentor_calendar_auth_consent_status_check | CHECK |  | public.mentor_calendar_auth.consent_status |
| public.mentor_calendar_auth | mentor_calendar_auth_mentor_id_fkey | FOREIGN KEY | mentor_id | public.profiles.id |
| public.mentor_calendar_auth | mentor_calendar_auth_mentor_id_key | UNIQUE | mentor_id | public.mentor_calendar_auth.mentor_id |
| public.mentor_calendar_auth | mentor_calendar_auth_pkey | PRIMARY KEY | id | public.mentor_calendar_auth.id |
| public.mentor_profiles | 2200_21714_1_not_null | CHECK |  |  |
| public.mentor_profiles | mentor_profiles_pkey | PRIMARY KEY | id | public.mentor_profiles.id |
| public.mentor_profiles | mentor_profiles_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.mentors | 2200_19757_13_not_null | CHECK |  |  |
| public.mentors | 2200_19757_1_not_null | CHECK |  |  |
| public.mentors | mentors_pkey | PRIMARY KEY | id | public.mentors.id |
| public.mentors | mentors_status_check | CHECK |  | public.mentors.status |
| public.mentors | mentors_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.mentorship_appointments | 2200_21730_1_not_null | CHECK |  |  |
| public.mentorship_appointments | 2200_21730_4_not_null | CHECK |  |  |
| public.mentorship_appointments | mentorship_appointments_availability_id_fkey | FOREIGN KEY | availability_id | public.mentor_availability.id |
| public.mentorship_appointments | mentorship_appointments_mentee_id_fkey | FOREIGN KEY | mentee_id | public.mentee_profiles.id |
| public.mentorship_appointments | mentorship_appointments_pkey | PRIMARY KEY | id | public.mentorship_appointments.id |
| public.mentorship_appointments | mentorship_appointments_status_check | CHECK |  | public.mentorship_appointments.status |
| public.mentorship_audit_log | 2200_21741_12_not_null | CHECK |  |  |
| public.mentorship_audit_log | 2200_21741_13_not_null | CHECK |  |  |
| public.mentorship_audit_log | 2200_21741_1_not_null | CHECK |  |  |
| public.mentorship_audit_log | 2200_21741_4_not_null | CHECK |  |  |
| public.mentorship_audit_log | 2200_21741_5_not_null | CHECK |  |  |
| public.mentorship_audit_log | 2200_21741_6_not_null | CHECK |  |  |
| public.mentorship_audit_log | mentorship_audit_log_actor_id_fkey | FOREIGN KEY | actor_id | public.profiles.id |
| public.mentorship_audit_log | mentorship_audit_log_pkey | PRIMARY KEY | id | public.mentorship_audit_log.id |
| public.mentorship_feedback | 2200_21751_1_not_null | CHECK |  |  |
| public.mentorship_feedback | fk_feedback_request | FOREIGN KEY | mentorship_request_id | public.mentorship_requests.id |
| public.mentorship_feedback | mentorship_feedback_mentorship_request_id_fkey | FOREIGN KEY | mentorship_request_id | public.mentorship_requests.id |
| public.mentorship_feedback | mentorship_feedback_pkey | PRIMARY KEY | id | public.mentorship_feedback.id |
| public.mentorship_feedback | mentorship_feedback_rating_check | CHECK |  | public.mentorship_feedback.rating |
| public.mentorship_feedback | mentorship_feedback_submitted_by_fkey | FOREIGN KEY | submitted_by | public.profiles.id |
| public.mentorship_goals | 2200_21759_1_not_null | CHECK |  |  |
| public.mentorship_goals | 2200_21759_2_not_null | CHECK |  |  |
| public.mentorship_goals | 2200_21759_3_not_null | CHECK |  |  |
| public.mentorship_goals | 2200_21759_5_not_null | CHECK |  |  |
| public.mentorship_goals | mentorship_goals_created_by_fkey | FOREIGN KEY | created_by | public.profiles.id |
| public.mentorship_goals | mentorship_goals_goal_category_check | CHECK |  | public.mentorship_goals.goal_category |
| public.mentorship_goals | mentorship_goals_mentorship_id_fkey | FOREIGN KEY | mentorship_id | public.mentorship_relationships.id |
| public.mentorship_goals | mentorship_goals_pkey | PRIMARY KEY | id | public.mentorship_goals.id |
| public.mentorship_goals | mentorship_goals_progress_percentage_check | CHECK |  | public.mentorship_goals.progress_percentage |
| public.mentorship_goals | mentorship_goals_status_check | CHECK |  | public.mentorship_goals.status |
| public.mentorship_messages | 2200_21773_1_not_null | CHECK |  |  |
| public.mentorship_messages | 2200_21773_4_not_null | CHECK |  |  |
| public.mentorship_messages | 2200_21773_6_not_null | CHECK |  |  |
| public.mentorship_messages | mentorship_messages_mentorship_request_id_fkey | FOREIGN KEY | mentorship_request_id | public.mentorship_requests.id |
| public.mentorship_messages | mentorship_messages_pkey | PRIMARY KEY | id | public.mentorship_messages.id |
| public.mentorship_messages | mentorship_messages_sender_id_fkey | FOREIGN KEY | sender_id | public.profiles.id |
| public.mentorship_plans | 2200_21781_1_not_null | CHECK |  |  |
| public.mentorship_plans | 2200_21781_4_not_null | CHECK |  |  |
| public.mentorship_plans | mentorship_plans_mentee_id_fkey | FOREIGN KEY | mentee_id | public.profiles.id |
| public.mentorship_plans | mentorship_plans_mentor_id_fkey | FOREIGN KEY | mentor_id | public.profiles.id |
| public.mentorship_plans | mentorship_plans_pkey | PRIMARY KEY | id | public.mentorship_plans.id |
| public.mentorship_plans | mentorship_plans_status_check | CHECK |  | public.mentorship_plans.status |
| public.mentorship_programs | 2200_21792_1_not_null | CHECK |  |  |
| public.mentorship_programs | 2200_21792_2_not_null | CHECK |  |  |
| public.mentorship_programs | 2200_21792_9_not_null | CHECK |  |  |
| public.mentorship_programs | mentorship_programs_pkey | PRIMARY KEY | id | public.mentorship_programs.id |
| public.mentorship_progress | 2200_21802_1_not_null | CHECK |  |  |
| public.mentorship_progress | 2200_21802_2_not_null | CHECK |  |  |
| public.mentorship_progress | 2200_21802_3_not_null | CHECK |  |  |
| public.mentorship_progress | mentorship_progress_mentorship_id_fkey | FOREIGN KEY | mentorship_id | public.mentorship_relationships.id |
| public.mentorship_progress | mentorship_progress_pkey | PRIMARY KEY | id | public.mentorship_progress.id |
| public.mentorship_progress | mentorship_progress_status_check | CHECK |  | public.mentorship_progress.status |
| public.mentorship_progress | mentorship_progress_updated_by_fkey | FOREIGN KEY | updated_by | public.profiles.id |
| public.mentorship_rate_limits | 2200_21812_1_not_null | CHECK |  |  |
| public.mentorship_rate_limits | 2200_21812_2_not_null | CHECK |  |  |
| public.mentorship_rate_limits | 2200_21812_3_not_null | CHECK |  |  |
| public.mentorship_rate_limits | 2200_21812_4_not_null | CHECK |  |  |
| public.mentorship_rate_limits | 2200_21812_5_not_null | CHECK |  |  |
| public.mentorship_rate_limits | mentorship_rate_limits_pkey | PRIMARY KEY | user_id | public.mentorship_rate_limits.user_id |
| public.mentorship_rate_limits | mentorship_rate_limits_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.mentorship_relationships | 2200_19769_1_not_null | CHECK |  |  |
| public.mentorship_relationships | 2200_19769_22_not_null | CHECK |  |  |
| public.mentorship_relationships | 2200_19769_25_not_null | CHECK |  |  |
| public.mentorship_relationships | mentorship_relationships_calendar_event_status_check | CHECK |  | public.mentorship_relationships.calendar_event_status |
| public.mentorship_relationships | mentorship_relationships_check_end_after_start | CHECK |  | public.mentorship_relationships.start_date |
| public.mentorship_relationships | mentorship_relationships_check_end_after_start | CHECK |  | public.mentorship_relationships.end_date |
| public.mentorship_relationships | mentorship_relationships_deleted_by_fkey | FOREIGN KEY | deleted_by | public.profiles.id |
| public.mentorship_relationships | mentorship_relationships_dm_thread_id_fkey | FOREIGN KEY | dm_thread_id | public.dm_threads.id |
| public.mentorship_relationships | mentorship_relationships_mentee_id_fkey | FOREIGN KEY | mentee_id | public.profiles.id |
| public.mentorship_relationships | mentorship_relationships_mentor_id_fkey | FOREIGN KEY | mentor_id | public.profiles.id |
| public.mentorship_relationships | mentorship_relationships_mentor_id_mentee_id_program_id_key | UNIQUE | mentee_id | public.mentorship_relationships.mentor_id |
| public.mentorship_relationships | mentorship_relationships_mentor_id_mentee_id_program_id_key | UNIQUE | mentor_id | public.mentorship_relationships.mentee_id |
| public.mentorship_relationships | mentorship_relationships_mentor_id_mentee_id_program_id_key | UNIQUE | program_id | public.mentorship_relationships.mentor_id |
| public.mentorship_relationships | mentorship_relationships_mentor_id_mentee_id_program_id_key | UNIQUE | mentor_id | public.mentorship_relationships.mentor_id |
| public.mentorship_relationships | mentorship_relationships_mentor_id_mentee_id_program_id_key | UNIQUE | program_id | public.mentorship_relationships.program_id |
| public.mentorship_relationships | mentorship_relationships_mentor_id_mentee_id_program_id_key | UNIQUE | mentee_id | public.mentorship_relationships.program_id |
| public.mentorship_relationships | mentorship_relationships_mentor_id_mentee_id_program_id_key | UNIQUE | mentor_id | public.mentorship_relationships.program_id |
| public.mentorship_relationships | mentorship_relationships_mentor_id_mentee_id_program_id_key | UNIQUE | program_id | public.mentorship_relationships.mentee_id |
| public.mentorship_relationships | mentorship_relationships_mentor_id_mentee_id_program_id_key | UNIQUE | mentee_id | public.mentorship_relationships.mentee_id |
| public.mentorship_relationships | mentorship_relationships_no_self_mentee | CHECK |  | public.mentorship_relationships.mentee_id |
| public.mentorship_relationships | mentorship_relationships_no_self_mentee | CHECK |  | public.mentorship_relationships.mentor_id |
| public.mentorship_relationships | mentorship_relationships_pkey | PRIMARY KEY | id | public.mentorship_relationships.id |
| public.mentorship_relationships | mentorship_relationships_program_id_fkey | FOREIGN KEY | program_id | public.mentorship_programs.id |
| public.mentorship_relationships | mentorship_relationships_progress_percentage_check | CHECK |  | public.mentorship_relationships.progress_percentage |
| public.mentorship_relationships | mentorship_relationships_status_allowed | CHECK |  | public.mentorship_relationships.status |
| public.mentorship_requests | 2200_21819_1_not_null | CHECK |  |  |
| public.mentorship_requests | 2200_21819_22_not_null | CHECK |  |  |
| public.mentorship_requests | check_duration_minutes | CHECK |  | public.mentorship_requests.duration_minutes |
| public.mentorship_requests | check_scheduled_time_order | CHECK |  | public.mentorship_requests.scheduled_end_time |
| public.mentorship_requests | check_scheduled_time_order | CHECK |  | public.mentorship_requests.scheduled_start_time |
| public.mentorship_requests | mentorship_requests_check_not_self | CHECK |  | public.mentorship_requests.mentor_id |
| public.mentorship_requests | mentorship_requests_check_not_self | CHECK |  | public.mentorship_requests.mentee_id |
| public.mentorship_requests | mentorship_requests_deleted_by_fkey | FOREIGN KEY | deleted_by | public.profiles.id |
| public.mentorship_requests | mentorship_requests_mentee_id_fkey | FOREIGN KEY | mentee_id | public.profiles.id |
| public.mentorship_requests | mentorship_requests_mentor_id_fkey | FOREIGN KEY | mentor_id | public.profiles.id |
| public.mentorship_requests | mentorship_requests_no_self_mentee | CHECK |  | public.mentorship_requests.mentor_id |
| public.mentorship_requests | mentorship_requests_no_self_mentee | CHECK |  | public.mentorship_requests.mentee_id |
| public.mentorship_requests | mentorship_requests_no_self_request | CHECK |  | public.mentorship_requests.mentee_id |
| public.mentorship_requests | mentorship_requests_no_self_request | CHECK |  | public.mentorship_requests.mentor_id |
| public.mentorship_requests | mentorship_requests_pkey | PRIMARY KEY | id | public.mentorship_requests.id |
| public.mentorship_requests | mentorship_requests_status_check | CHECK |  | public.mentorship_requests.status |
| public.mentorship_schedule_audit | 2200_21838_12_not_null | CHECK |  |  |
| public.mentorship_schedule_audit | 2200_21838_13_not_null | CHECK |  |  |
| public.mentorship_schedule_audit | 2200_21838_1_not_null | CHECK |  |  |
| public.mentorship_schedule_audit | 2200_21838_2_not_null | CHECK |  |  |
| public.mentorship_schedule_audit | 2200_21838_3_not_null | CHECK |  |  |
| public.mentorship_schedule_audit | mentorship_schedule_audit_action_check | CHECK |  | public.mentorship_schedule_audit.action |
| public.mentorship_schedule_audit | mentorship_schedule_audit_performed_by_fk | FOREIGN KEY | performed_by | public.profiles.id |
| public.mentorship_schedule_audit | mentorship_schedule_audit_pkey | PRIMARY KEY | id | public.mentorship_schedule_audit.id |
| public.mentorship_schedule_audit | mentorship_schedule_audit_request_fk | FOREIGN KEY | mentorship_request_id | public.mentorship_requests.id |
| public.mentorship_session_feedback | 2200_21848_1_not_null | CHECK |  |  |
| public.mentorship_session_feedback | 2200_21848_2_not_null | CHECK |  |  |
| public.mentorship_session_feedback | 2200_21848_3_not_null | CHECK |  |  |
| public.mentorship_session_feedback | mentorship_session_feedback_pkey | PRIMARY KEY | id | public.mentorship_session_feedback.id |
| public.mentorship_session_feedback | mentorship_session_feedback_rating_check | CHECK |  | public.mentorship_session_feedback.rating |
| public.mentorship_session_feedback | mentorship_session_feedback_session_id_fkey | FOREIGN KEY | session_id | public.sessions_history.id |
| public.mentorship_session_feedback | mentorship_session_feedback_submitted_by_fkey | FOREIGN KEY | submitted_by | public.profiles.id |
| public.mentorship_sessions | 2200_21856_11_not_null | CHECK |  |  |
| public.mentorship_sessions | 2200_21856_1_not_null | CHECK |  |  |
| public.mentorship_sessions | 2200_21856_3_not_null | CHECK |  |  |
| public.mentorship_sessions | fk_sessions_request | FOREIGN KEY | mentorship_request_id | public.mentorship_requests.id |
| public.mentorship_sessions | mentorship_sessions_mentorship_request_id_fkey | FOREIGN KEY | mentorship_request_id | public.mentorship_requests.id |
| public.mentorship_sessions | mentorship_sessions_pkey | PRIMARY KEY | id | public.mentorship_sessions.id |
| public.mentorships | 2200_21869_1_not_null | CHECK |  |  |
| public.mentorships | 2200_21869_2_not_null | CHECK |  |  |
| public.mentorships | 2200_21869_3_not_null | CHECK |  |  |
| public.mentorships | 2200_21869_4_not_null | CHECK |  |  |
| public.mentorships | 2200_21869_5_not_null | CHECK |  |  |
| public.mentorships | 2200_21869_7_not_null | CHECK |  |  |
| public.mentorships | mentorships_mentee_id_fkey | FOREIGN KEY | mentee_id |  |
| public.mentorships | mentorships_mentor_id_fkey | FOREIGN KEY | mentor_id |  |
| public.mentorships | mentorships_mentor_id_mentee_id_key | UNIQUE | mentor_id | public.mentorships.mentee_id |
| public.mentorships | mentorships_mentor_id_mentee_id_key | UNIQUE | mentee_id | public.mentorships.mentee_id |
| public.mentorships | mentorships_mentor_id_mentee_id_key | UNIQUE | mentor_id | public.mentorships.mentor_id |
| public.mentorships | mentorships_mentor_id_mentee_id_key | UNIQUE | mentee_id | public.mentorships.mentor_id |
| public.mentorships | mentorships_pkey | PRIMARY KEY | id | public.mentorships.id |
| public.mentorships | mentorships_status_check | CHECK |  | public.mentorships.status |
| public.messages | 2200_21879_11_not_null | CHECK |  |  |
| public.messages | 2200_21879_1_not_null | CHECK |  |  |
| public.messages | 2200_21879_2_not_null | CHECK |  |  |
| public.messages | 2200_21879_3_not_null | CHECK |  |  |
| public.messages | 2200_21879_4_not_null | CHECK |  |  |
| public.messages | 2200_21879_5_not_null | CHECK |  |  |
| public.messages | messages_content_check | CHECK |  | public.messages.content |
| public.messages | messages_conversation_id_fkey | FOREIGN KEY | conversation_id | public.conversations.id |
| public.messages | messages_pkey | PRIMARY KEY | id | public.messages.id |
| public.messages | messages_recipient_id_fkey | FOREIGN KEY | recipient_id | public.profiles.id |
| public.messages | messages_sender_id_fkey | FOREIGN KEY | sender_id | public.profiles.id |
| public.module_templates | 2200_21889_11_not_null | CHECK |  |  |
| public.module_templates | 2200_21889_13_not_null | CHECK |  |  |
| public.module_templates | 2200_21889_14_not_null | CHECK |  |  |
| public.module_templates | 2200_21889_1_not_null | CHECK |  |  |
| public.module_templates | 2200_21889_2_not_null | CHECK |  |  |
| public.module_templates | 2200_21889_3_not_null | CHECK |  |  |
| public.module_templates | 2200_21889_4_not_null | CHECK |  |  |
| public.module_templates | 2200_21889_5_not_null | CHECK |  |  |
| public.module_templates | 2200_21889_6_not_null | CHECK |  |  |
| public.module_templates | 2200_21889_7_not_null | CHECK |  |  |
| public.module_templates | 2200_21889_8_not_null | CHECK |  |  |
| public.module_templates | module_templates_discipline_module_key | UNIQUE | module | public.module_templates.module |
| public.module_templates | module_templates_discipline_module_key | UNIQUE | discipline | public.module_templates.module |
| public.module_templates | module_templates_discipline_module_key | UNIQUE | module | public.module_templates.discipline |
| public.module_templates | module_templates_discipline_module_key | UNIQUE | discipline | public.module_templates.discipline |
| public.module_templates | module_templates_pkey | PRIMARY KEY | id | public.module_templates.id |
| public.module_templates | module_templates_status_check | CHECK |  | public.module_templates.status |
| public.module_templates | module_templates_template_key_key | UNIQUE | template_key | public.module_templates.template_key |
| public.networking_group_members | 2200_21903_1_not_null | CHECK |  |  |
| public.networking_group_members | networking_group_members_group_id_fkey | FOREIGN KEY | group_id | public.networking_groups.id |
| public.networking_group_members | networking_group_members_group_id_user_id_key | UNIQUE | group_id | public.networking_group_members.user_id |
| public.networking_group_members | networking_group_members_group_id_user_id_key | UNIQUE | user_id | public.networking_group_members.user_id |
| public.networking_group_members | networking_group_members_group_id_user_id_key | UNIQUE | group_id | public.networking_group_members.group_id |
| public.networking_group_members | networking_group_members_group_id_user_id_key | UNIQUE | user_id | public.networking_group_members.group_id |
| public.networking_group_members | networking_group_members_pkey | PRIMARY KEY | id | public.networking_group_members.id |
| public.networking_group_members | networking_group_members_user_id_fkey | FOREIGN KEY | user_id |  |
| public.networking_groups | 2200_21911_1_not_null | CHECK |  |  |
| public.networking_groups | 2200_21911_2_not_null | CHECK |  |  |
| public.networking_groups | 2200_21911_9_not_null | CHECK |  |  |
| public.networking_groups | networking_groups_pkey | PRIMARY KEY | id | public.networking_groups.id |
| public.news | 2200_21920_1_not_null | CHECK |  |  |
| public.news | 2200_21920_21_not_null | CHECK |  |  |
| public.news | 2200_21920_2_not_null | CHECK |  |  |
| public.news | 2200_21920_3_not_null | CHECK |  |  |
| public.news | 2200_21920_4_not_null | CHECK |  |  |
| public.news | 2200_21920_8_not_null | CHECK |  |  |
| public.news | news_author_id_fkey | FOREIGN KEY | author_id | public.profiles.id |
| public.news | news_category_id_fkey | FOREIGN KEY | category_id | public.news_categories.id |
| public.news | news_featured_image_url_check | CHECK |  | public.news.featured_image_url |
| public.news | news_group_id_fkey | FOREIGN KEY | group_id | public.groups.id |
| public.news | news_pkey | PRIMARY KEY | id | public.news.id |
| public.news | news_slug_key | UNIQUE | slug | public.news.slug |
| public.news | news_status_check | CHECK |  | public.news.status |
| public.news_audit_log | 2200_21934_11_not_null | CHECK |  |  |
| public.news_audit_log | 2200_21934_12_not_null | CHECK |  |  |
| public.news_audit_log | 2200_21934_1_not_null | CHECK |  |  |
| public.news_audit_log | 2200_21934_3_not_null | CHECK |  |  |
| public.news_audit_log | 2200_21934_4_not_null | CHECK |  |  |
| public.news_audit_log | news_audit_log_action_check | CHECK |  | public.news_audit_log.action |
| public.news_audit_log | news_audit_log_actor_id_fkey | FOREIGN KEY | actor_id | public.profiles.id |
| public.news_audit_log | news_audit_log_entity_id_fkey | FOREIGN KEY | entity_id | public.news.id |
| public.news_audit_log | news_audit_log_pkey | PRIMARY KEY | id | public.news_audit_log.id |
| public.news_categories | 2200_21945_1_not_null | CHECK |  |  |
| public.news_categories | 2200_21945_2_not_null | CHECK |  |  |
| public.news_categories | 2200_21945_3_not_null | CHECK |  |  |
| public.news_categories | news_categories_pkey | PRIMARY KEY | id | public.news_categories.id |
| public.news_categories | news_categories_slug_key | UNIQUE | slug | public.news_categories.slug |
| public.news_comment_audit_log | 2200_21952_10_not_null | CHECK |  |  |
| public.news_comment_audit_log | 2200_21952_1_not_null | CHECK |  |  |
| public.news_comment_audit_log | 2200_21952_3_not_null | CHECK |  |  |
| public.news_comment_audit_log | 2200_21952_4_not_null | CHECK |  |  |
| public.news_comment_audit_log | 2200_21952_5_not_null | CHECK |  |  |
| public.news_comment_audit_log | 2200_21952_9_not_null | CHECK |  |  |
| public.news_comment_audit_log | news_comment_audit_log_action_check | CHECK |  | public.news_comment_audit_log.action |
| public.news_comment_audit_log | news_comment_audit_log_actor_id_fkey | FOREIGN KEY | actor_id | public.profiles.id |
| public.news_comment_audit_log | news_comment_audit_log_pkey | PRIMARY KEY | id | public.news_comment_audit_log.id |
| public.news_comments | 2200_21962_1_not_null | CHECK |  |  |
| public.news_comments | 2200_21962_2_not_null | CHECK |  |  |
| public.news_comments | 2200_21962_3_not_null | CHECK |  |  |
| public.news_comments | 2200_21962_4_not_null | CHECK |  |  |
| public.news_comments | news_comments_news_id_fkey | FOREIGN KEY | news_id | public.news.id |
| public.news_comments | news_comments_parent_id_fkey | FOREIGN KEY | parent_id | public.news_comments.id |
| public.news_comments | news_comments_pkey | PRIMARY KEY | id | public.news_comments.id |
| public.news_comments | news_comments_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.news_views | 2200_21970_1_not_null | CHECK |  |  |
| public.news_views | 2200_21970_2_not_null | CHECK |  |  |
| public.news_views | news_views_news_id_fkey | FOREIGN KEY | news_id | public.news.id |
| public.news_views | news_views_news_id_user_id_key | UNIQUE | news_id | public.news_views.news_id |
| public.news_views | news_views_news_id_user_id_key | UNIQUE | user_id | public.news_views.user_id |
| public.news_views | news_views_news_id_user_id_key | UNIQUE | news_id | public.news_views.user_id |
| public.news_views | news_views_news_id_user_id_key | UNIQUE | user_id | public.news_views.news_id |
| public.news_views | news_views_pkey | PRIMARY KEY | id | public.news_views.id |
| public.news_views | news_views_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.notification_audit | 2200_21977_1_not_null | CHECK |  |  |
| public.notification_audit | 2200_21977_2_not_null | CHECK |  |  |
| public.notification_audit | 2200_21977_4_not_null | CHECK |  |  |
| public.notification_audit | 2200_21977_5_not_null | CHECK |  |  |
| public.notification_audit | 2200_21977_6_not_null | CHECK |  |  |
| public.notification_audit | 2200_21977_7_not_null | CHECK |  |  |
| public.notification_audit | 2200_21977_8_not_null | CHECK |  |  |
| public.notification_audit | notification_audit_pkey | PRIMARY KEY | id | public.notification_audit.id |
| public.notification_audit_log | 2200_21987_10_not_null | CHECK |  |  |
| public.notification_audit_log | 2200_21987_11_not_null | CHECK |  |  |
| public.notification_audit_log | 2200_21987_1_not_null | CHECK |  |  |
| public.notification_audit_log | 2200_21987_3_not_null | CHECK |  |  |
| public.notification_audit_log | 2200_21987_4_not_null | CHECK |  |  |
| public.notification_audit_log | 2200_21987_6_not_null | CHECK |  |  |
| public.notification_audit_log | 2200_21987_9_not_null | CHECK |  |  |
| public.notification_audit_log | notification_audit_log_notification_id_fkey | FOREIGN KEY | notification_id | public.notifications.id |
| public.notification_audit_log | notification_audit_log_pkey | PRIMARY KEY | id | public.notification_audit_log.id |
| public.notification_delivery_log | 2200_21998_10_not_null | CHECK |  |  |
| public.notification_delivery_log | 2200_21998_1_not_null | CHECK |  |  |
| public.notification_delivery_log | fk_notification_delivery_log_notification_id | FOREIGN KEY | notification_id | public.notifications.id |
| public.notification_delivery_log | notification_delivery_log_pkey | PRIMARY KEY | id | public.notification_delivery_log.id |
| public.notification_digest_queue | 2200_22005_10_not_null | CHECK |  |  |
| public.notification_digest_queue | 2200_22005_1_not_null | CHECK |  |  |
| public.notification_digest_queue | 2200_22005_2_not_null | CHECK |  |  |
| public.notification_digest_queue | 2200_22005_3_not_null | CHECK |  |  |
| public.notification_digest_queue | 2200_22005_4_not_null | CHECK |  |  |
| public.notification_digest_queue | 2200_22005_5_not_null | CHECK |  |  |
| public.notification_digest_queue | 2200_22005_6_not_null | CHECK |  |  |
| public.notification_digest_queue | 2200_22005_7_not_null | CHECK |  |  |
| public.notification_digest_queue | 2200_22005_8_not_null | CHECK |  |  |
| public.notification_digest_queue | notification_digest_queue_pkey | PRIMARY KEY | id | public.notification_digest_queue.id |
| public.notification_digest_queue | notification_digest_queue_recipient_id_fkey | FOREIGN KEY | recipient_id | public.profiles.id |
| public.notification_digests | 2200_22018_1_not_null | CHECK |  |  |
| public.notification_digests | 2200_22018_2_not_null | CHECK |  |  |
| public.notification_digests | 2200_22018_3_not_null | CHECK |  |  |
| public.notification_digests | 2200_22018_4_not_null | CHECK |  |  |
| public.notification_digests | 2200_22018_5_not_null | CHECK |  |  |
| public.notification_digests | 2200_22018_6_not_null | CHECK |  |  |
| public.notification_digests | 2200_22018_7_not_null | CHECK |  |  |
| public.notification_digests | notification_digests_digest_type_check | CHECK |  | public.notification_digests.digest_type |
| public.notification_digests | notification_digests_pkey | PRIMARY KEY | id | public.notification_digests.id |
| public.notification_digests | notification_digests_recipient_id_digest_type_status_key | UNIQUE | digest_type | public.notification_digests.digest_type |
| public.notification_digests | notification_digests_recipient_id_digest_type_status_key | UNIQUE | recipient_id | public.notification_digests.status |
| public.notification_digests | notification_digests_recipient_id_digest_type_status_key | UNIQUE | digest_type | public.notification_digests.status |
| public.notification_digests | notification_digests_recipient_id_digest_type_status_key | UNIQUE | status | public.notification_digests.status |
| public.notification_digests | notification_digests_recipient_id_digest_type_status_key | UNIQUE | recipient_id | public.notification_digests.recipient_id |
| public.notification_digests | notification_digests_recipient_id_digest_type_status_key | UNIQUE | digest_type | public.notification_digests.recipient_id |
| public.notification_digests | notification_digests_recipient_id_digest_type_status_key | UNIQUE | status | public.notification_digests.recipient_id |
| public.notification_digests | notification_digests_recipient_id_digest_type_status_key | UNIQUE | status | public.notification_digests.digest_type |
| public.notification_digests | notification_digests_recipient_id_digest_type_status_key | UNIQUE | recipient_id | public.notification_digests.digest_type |
| public.notification_digests | notification_digests_recipient_id_fkey | FOREIGN KEY | recipient_id | public.profiles.id |
| public.notification_digests | notification_digests_status_check | CHECK |  | public.notification_digests.status |
| public.notification_events | 2200_22032_1_not_null | CHECK |  |  |
| public.notification_events | 2200_22032_2_not_null | CHECK |  |  |
| public.notification_events | 2200_22032_3_not_null | CHECK |  |  |
| public.notification_events | 2200_22032_4_not_null | CHECK |  |  |
| public.notification_events | 2200_22032_5_not_null | CHECK |  |  |
| public.notification_events | 2200_22032_6_not_null | CHECK |  |  |
| public.notification_events | 2200_22032_7_not_null | CHECK |  |  |
| public.notification_events | 2200_22032_9_not_null | CHECK |  |  |
| public.notification_events | notification_events_actor_profile_id_fkey | FOREIGN KEY | actor_profile_id | public.profiles.id |
| public.notification_events | notification_events_idempotent | UNIQUE | idempotency_key | public.notification_events.idempotency_key |
| public.notification_events | notification_events_pkey | PRIMARY KEY | id | public.notification_events.id |
| public.notification_preferences | 2200_19835_1_not_null | CHECK |  |  |
| public.notification_preferences | 2200_19835_3_not_null | CHECK |  |  |
| public.notification_preferences | 2200_19835_9_not_null | CHECK |  |  |
| public.notification_preferences | notification_preferences_pkey | PRIMARY KEY | id | public.notification_preferences.id |
| public.notification_preferences | notification_preferences_user_fk | FOREIGN KEY | user_id | public.profiles.id |
| public.notification_preferences | notification_preferences_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.notification_preferences | notification_preferences_user_id_notification_type_key | UNIQUE | user_id | public.notification_preferences.user_id |
| public.notification_preferences | notification_preferences_user_id_notification_type_key | UNIQUE | user_id | public.notification_preferences.notification_type |
| public.notification_preferences | notification_preferences_user_id_notification_type_key | UNIQUE | notification_type | public.notification_preferences.notification_type |
| public.notification_preferences | notification_preferences_user_id_notification_type_key | UNIQUE | notification_type | public.notification_preferences.user_id |
| public.notification_provider_configs | 2200_22040_1_not_null | CHECK |  |  |
| public.notification_provider_configs | 2200_22040_2_not_null | CHECK |  |  |
| public.notification_provider_configs | 2200_22040_3_not_null | CHECK |  |  |
| public.notification_provider_configs | 2200_22040_5_not_null | CHECK |  |  |
| public.notification_provider_configs | notification_provider_configs_pkey | PRIMARY KEY | key | public.notification_provider_configs.key |
| public.notifications | 2200_19856_15_not_null | CHECK |  |  |
| public.notifications | 2200_19856_17_not_null | CHECK |  |  |
| public.notifications | 2200_19856_1_not_null | CHECK |  |  |
| public.notifications | 2200_19856_21_not_null | CHECK |  |  |
| public.notifications | 2200_19856_3_not_null | CHECK |  |  |
| public.notifications | 2200_19856_8_not_null | CHECK |  |  |
| public.notifications | 2200_19856_9_not_null | CHECK |  |  |
| public.notifications | chk_notifications_link_format | CHECK |  | public.notifications.link |
| public.notifications | chk_notifications_type | CHECK |  | public.notifications.type |
| public.notifications | fk_notification_event | FOREIGN KEY | event_id | public.events.id |
| public.notifications | fk_notification_recipient | FOREIGN KEY | recipient_id | public.profiles.id |
| public.notifications | fk_notification_sender | FOREIGN KEY | sender_id | public.profiles.id |
| public.notifications | fk_notifications_recipient | FOREIGN KEY | recipient_id | public.profiles.id |
| public.notifications | fk_notifications_sender | FOREIGN KEY | sender_id | public.profiles.id |
| public.notifications | notifications_link_internal_only | CHECK |  | public.notifications.link |
| public.notifications | notifications_pkey | PRIMARY KEY | id | public.notifications.id |
| public.notifications | notifications_profile_id_fkey | FOREIGN KEY | profile_id | public.profiles.id |
| public.notifications | notifications_recipient_fk | FOREIGN KEY | recipient_id | public.profiles.id |
| public.offer_letters | 2200_22054_10_not_null | CHECK |  |  |
| public.offer_letters | 2200_22054_15_not_null | CHECK |  |  |
| public.offer_letters | 2200_22054_1_not_null | CHECK |  |  |
| public.offer_letters | 2200_22054_2_not_null | CHECK |  |  |
| public.offer_letters | 2200_22054_3_not_null | CHECK |  |  |
| public.offer_letters | 2200_22054_4_not_null | CHECK |  |  |
| public.offer_letters | 2200_22054_5_not_null | CHECK |  |  |
| public.offer_letters | 2200_22054_6_not_null | CHECK |  |  |
| public.offer_letters | 2200_22054_7_not_null | CHECK |  |  |
| public.offer_letters | offer_letters_applicant_id_fkey | FOREIGN KEY | applicant_id |  |
| public.offer_letters | offer_letters_application_id_fkey | FOREIGN KEY | application_id | public.job_applications.id |
| public.offer_letters | offer_letters_employer_id_fkey | FOREIGN KEY | employer_id |  |
| public.offer_letters | offer_letters_job_id_fkey | FOREIGN KEY | job_id | public.jobs.id |
| public.offer_letters | offer_letters_offer_source_check | CHECK |  | public.offer_letters.offer_source |
| public.offer_letters | offer_letters_pkey | PRIMARY KEY | id | public.offer_letters.id |
| public.offer_letters | offer_letters_status_check | CHECK |  | public.offer_letters.status |
| public.package_features | 2200_22067_1_not_null | CHECK |  |  |
| public.package_features | 2200_22067_2_not_null | CHECK |  |  |
| public.package_features | 2200_22067_3_not_null | CHECK |  |  |
| public.package_features | 2200_22067_4_not_null | CHECK |  |  |
| public.package_features | 2200_22067_5_not_null | CHECK |  |  |
| public.package_features | 2200_22067_6_not_null | CHECK |  |  |
| public.package_features | package_features_feature_key_fkey | FOREIGN KEY | feature_key | public.feature_catalog.feature_key |
| public.package_features | package_features_package_id_feature_key_key | UNIQUE | package_id | public.package_features.feature_key |
| public.package_features | package_features_package_id_feature_key_key | UNIQUE | package_id | public.package_features.package_id |
| public.package_features | package_features_package_id_feature_key_key | UNIQUE | feature_key | public.package_features.package_id |
| public.package_features | package_features_package_id_feature_key_key | UNIQUE | feature_key | public.package_features.feature_key |
| public.package_features | package_features_package_id_fkey | FOREIGN KEY | package_id | public.packages.id |
| public.package_features | package_features_pkey | PRIMARY KEY | id | public.package_features.id |
| public.packages | 2200_22076_10_not_null | CHECK |  |  |
| public.packages | 2200_22076_11_not_null | CHECK |  |  |
| public.packages | 2200_22076_12_not_null | CHECK |  |  |
| public.packages | 2200_22076_13_not_null | CHECK |  |  |
| public.packages | 2200_22076_1_not_null | CHECK |  |  |
| public.packages | 2200_22076_2_not_null | CHECK |  |  |
| public.packages | 2200_22076_3_not_null | CHECK |  |  |
| public.packages | 2200_22076_5_not_null | CHECK |  |  |
| public.packages | 2200_22076_6_not_null | CHECK |  |  |
| public.packages | 2200_22076_7_not_null | CHECK |  |  |
| public.packages | 2200_22076_8_not_null | CHECK |  |  |
| public.packages | 2200_22076_9_not_null | CHECK |  |  |
| public.packages | packages_package_key_key | UNIQUE | package_key | public.packages.package_key |
| public.packages | packages_pkey | PRIMARY KEY | id | public.packages.id |
| public.password_reset_tokens | 2200_22091_1_not_null | CHECK |  |  |
| public.password_reset_tokens | 2200_22091_2_not_null | CHECK |  |  |
| public.password_reset_tokens | 2200_22091_3_not_null | CHECK |  |  |
| public.password_reset_tokens | 2200_22091_4_not_null | CHECK |  |  |
| public.password_reset_tokens | 2200_22091_6_not_null | CHECK |  |  |
| public.password_reset_tokens | password_reset_tokens_pkey | PRIMARY KEY | id | public.password_reset_tokens.id |
| public.password_reset_tokens | password_reset_tokens_profile_id_fkey | FOREIGN KEY | profile_id | public.profiles.id |
| public.password_reset_tokens | uq_reset_token_hash | UNIQUE | token_hash | public.password_reset_tokens.token_hash |
| public.payment_rate_limits | 2200_22098_1_not_null | CHECK |  |  |
| public.payment_rate_limits | 2200_22098_2_not_null | CHECK |  |  |
| public.payment_rate_limits | 2200_22098_3_not_null | CHECK |  |  |
| public.payment_rate_limits | 2200_22098_4_not_null | CHECK |  |  |
| public.payment_rate_limits | 2200_22098_5_not_null | CHECK |  |  |
| public.payment_rate_limits | payment_rate_limits_action_type_check | CHECK |  | public.payment_rate_limits.action_type |
| public.payment_rate_limits | payment_rate_limits_pkey | PRIMARY KEY | id | public.payment_rate_limits.id |
| public.payment_rate_limits | payment_rate_limits_user_id_action_type_window_start_key | UNIQUE | user_id | public.payment_rate_limits.action_type |
| public.payment_rate_limits | payment_rate_limits_user_id_action_type_window_start_key | UNIQUE | window_start | public.payment_rate_limits.window_start |
| public.payment_rate_limits | payment_rate_limits_user_id_action_type_window_start_key | UNIQUE | action_type | public.payment_rate_limits.window_start |
| public.payment_rate_limits | payment_rate_limits_user_id_action_type_window_start_key | UNIQUE | window_start | public.payment_rate_limits.user_id |
| public.payment_rate_limits | payment_rate_limits_user_id_action_type_window_start_key | UNIQUE | action_type | public.payment_rate_limits.user_id |
| public.payment_rate_limits | payment_rate_limits_user_id_action_type_window_start_key | UNIQUE | user_id | public.payment_rate_limits.user_id |
| public.payment_rate_limits | payment_rate_limits_user_id_action_type_window_start_key | UNIQUE | user_id | public.payment_rate_limits.window_start |
| public.payment_rate_limits | payment_rate_limits_user_id_action_type_window_start_key | UNIQUE | window_start | public.payment_rate_limits.action_type |
| public.payment_rate_limits | payment_rate_limits_user_id_action_type_window_start_key | UNIQUE | action_type | public.payment_rate_limits.action_type |
| public.payment_rate_limits | payment_rate_limits_user_id_fkey | FOREIGN KEY | user_id |  |
| public.payment_settings | 2200_22107_1_not_null | CHECK |  |  |
| public.payment_settings | 2200_22107_2_not_null | CHECK |  |  |
| public.payment_settings | 2200_22107_3_not_null | CHECK |  |  |
| public.payment_settings | payment_settings_pkey | PRIMARY KEY | key | public.payment_settings.key |
| public.payment_settings | payment_settings_updated_by_fkey | FOREIGN KEY | updated_by | public.profiles.id |
| public.payment_settings | payment_settings_value_type_check | CHECK |  | public.payment_settings.value_type |
| public.permissions | 2200_22114_1_not_null | CHECK |  |  |
| public.permissions | 2200_22114_2_not_null | CHECK |  |  |
| public.permissions | 2200_22114_4_not_null | CHECK |  |  |
| public.permissions | 2200_22114_5_not_null | CHECK |  |  |
| public.permissions | permissions_name_key | UNIQUE | name | public.permissions.name |
| public.permissions | permissions_pkey | PRIMARY KEY | id | public.permissions.id |
| public.placement_drives | 2200_22122_13_not_null | CHECK |  |  |
| public.placement_drives | 2200_22122_14_not_null | CHECK |  |  |
| public.placement_drives | 2200_22122_15_not_null | CHECK |  |  |
| public.placement_drives | 2200_22122_16_not_null | CHECK |  |  |
| public.placement_drives | 2200_22122_1_not_null | CHECK |  |  |
| public.placement_drives | 2200_22122_2_not_null | CHECK |  |  |
| public.placement_drives | 2200_22122_5_not_null | CHECK |  |  |
| public.placement_drives | 2200_22122_6_not_null | CHECK |  |  |
| public.placement_drives | 2200_22122_7_not_null | CHECK |  |  |
| public.placement_drives | 2200_22122_8_not_null | CHECK |  |  |
| public.placement_drives | placement_drives_company_id_fkey | FOREIGN KEY | company_id | public.companies.id |
| public.placement_drives | placement_drives_created_by_fkey | FOREIGN KEY | created_by | public.profiles.id |
| public.placement_drives | placement_drives_drive_type_check | CHECK |  | public.placement_drives.drive_type |
| public.placement_drives | placement_drives_pkey | PRIMARY KEY | id | public.placement_drives.id |
| public.placement_drives | placement_drives_season_check | CHECK |  | public.placement_drives.season |
| public.placement_drives | placement_drives_status_check | CHECK |  | public.placement_drives.status |
| public.placement_eligibility_overrides | 2200_22137_1_not_null | CHECK |  |  |
| public.placement_eligibility_overrides | 2200_22137_2_not_null | CHECK |  |  |
| public.placement_eligibility_overrides | 2200_22137_3_not_null | CHECK |  |  |
| public.placement_eligibility_overrides | 2200_22137_4_not_null | CHECK |  |  |
| public.placement_eligibility_overrides | 2200_22137_6_not_null | CHECK |  |  |
| public.placement_eligibility_overrides | placement_eligibility_overrides_application_id_fkey | FOREIGN KEY | application_id | public.job_applications.id |
| public.placement_eligibility_overrides | placement_eligibility_overrides_created_by_fkey | FOREIGN KEY | created_by | public.profiles.id |
| public.placement_eligibility_overrides | placement_eligibility_overrides_pkey | PRIMARY KEY | id | public.placement_eligibility_overrides.id |
| public.placement_eligibility_overrides | placement_eligibility_overrides_reason_check | CHECK |  | public.placement_eligibility_overrides.reason |
| public.placement_eligibility_rules | 2200_22145_14_not_null | CHECK |  |  |
| public.placement_eligibility_rules | 2200_22145_15_not_null | CHECK |  |  |
| public.placement_eligibility_rules | 2200_22145_1_not_null | CHECK |  |  |
| public.placement_eligibility_rules | 2200_22145_4_not_null | CHECK |  |  |
| public.placement_eligibility_rules | placement_eligibility_rules_created_by_fkey | FOREIGN KEY | created_by | public.profiles.id |
| public.placement_eligibility_rules | placement_eligibility_rules_job_id_fkey | FOREIGN KEY | job_id | public.jobs.id |
| public.placement_eligibility_rules | placement_eligibility_rules_max_backlogs_check | CHECK |  | public.placement_eligibility_rules.max_backlogs |
| public.placement_eligibility_rules | placement_eligibility_rules_min_cgpa_check | CHECK |  | public.placement_eligibility_rules.min_cgpa |
| public.placement_eligibility_rules | placement_eligibility_rules_pkey | PRIMARY KEY | id | public.placement_eligibility_rules.id |
| public.placement_eligibility_rules | placement_eligibility_rules_placement_drive_id_fkey | FOREIGN KEY | placement_drive_id | public.placement_drives.id |
| public.privacy_consents | 2200_22168_1_not_null | CHECK |  |  |
| public.privacy_consents | 2200_22168_2_not_null | CHECK |  |  |
| public.privacy_consents | 2200_22168_3_not_null | CHECK |  |  |
| public.privacy_consents | 2200_22168_4_not_null | CHECK |  |  |
| public.privacy_consents | 2200_22168_5_not_null | CHECK |  |  |
| public.privacy_consents | 2200_22168_7_not_null | CHECK |  |  |
| public.privacy_consents | 2200_22168_8_not_null | CHECK |  |  |
| public.privacy_consents | privacy_consents_consent_type_check | CHECK |  | public.privacy_consents.consent_type |
| public.privacy_consents | privacy_consents_pkey | PRIMARY KEY | id | public.privacy_consents.id |
| public.privacy_consents | privacy_consents_user_id_consent_type_key | UNIQUE | consent_type | public.privacy_consents.user_id |
| public.privacy_consents | privacy_consents_user_id_consent_type_key | UNIQUE | user_id | public.privacy_consents.consent_type |
| public.privacy_consents | privacy_consents_user_id_consent_type_key | UNIQUE | consent_type | public.privacy_consents.consent_type |
| public.privacy_consents | privacy_consents_user_id_consent_type_key | UNIQUE | user_id | public.privacy_consents.user_id |
| public.privacy_consents | privacy_consents_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.privacy_incidents | 2200_22178_10_not_null | CHECK |  |  |
| public.privacy_incidents | 2200_22178_11_not_null | CHECK |  |  |
| public.privacy_incidents | 2200_22178_1_not_null | CHECK |  |  |
| public.privacy_incidents | 2200_22178_2_not_null | CHECK |  |  |
| public.privacy_incidents | 2200_22178_3_not_null | CHECK |  |  |
| public.privacy_incidents | 2200_22178_4_not_null | CHECK |  |  |
| public.privacy_incidents | 2200_22178_5_not_null | CHECK |  |  |
| public.privacy_incidents | privacy_incidents_incident_type_check | CHECK |  | public.privacy_incidents.incident_type |
| public.privacy_incidents | privacy_incidents_pkey | PRIMARY KEY | id | public.privacy_incidents.id |
| public.privacy_incidents | privacy_incidents_reported_by_fkey | FOREIGN KEY | reported_by | public.profiles.id |
| public.privacy_incidents | privacy_incidents_severity_check | CHECK |  | public.privacy_incidents.severity |
| public.privacy_incidents | privacy_incidents_status_check | CHECK |  | public.privacy_incidents.status |
| public.profile_achievements | 2200_22195_10_not_null | CHECK |  |  |
| public.profile_achievements | 2200_22195_1_not_null | CHECK |  |  |
| public.profile_achievements | 2200_22195_2_not_null | CHECK |  |  |
| public.profile_achievements | 2200_22195_3_not_null | CHECK |  |  |
| public.profile_achievements | 2200_22195_4_not_null | CHECK |  |  |
| public.profile_achievements | 2200_22195_9_not_null | CHECK |  |  |
| public.profile_achievements | profile_achievements_pkey | PRIMARY KEY | id | public.profile_achievements.id |
| public.profile_achievements | profile_achievements_profile_id_fkey | FOREIGN KEY | profile_id | public.profiles.id |
| public.profile_approval_audit | 2200_19011_10_not_null | CHECK |  |  |
| public.profile_approval_audit | 2200_19011_12_not_null | CHECK |  |  |
| public.profile_approval_audit | 2200_19011_1_not_null | CHECK |  |  |
| public.profile_approval_audit | 2200_19011_2_not_null | CHECK |  |  |
| public.profile_approval_audit | profile_approval_audit_admin_fk | FOREIGN KEY | admin_id | public.profiles.id |
| public.profile_approval_audit | profile_approval_audit_decision_ck | CHECK |  | public.profile_approval_audit.decision |
| public.profile_approval_audit | profile_approval_audit_pkey | PRIMARY KEY | id | public.profile_approval_audit.id |
| public.profile_approval_audit | profile_approval_audit_profile_fk | FOREIGN KEY | profile_id | public.profiles.id |
| public.profile_approval_log | 2200_22208_1_not_null | CHECK |  |  |
| public.profile_approval_log | 2200_22208_2_not_null | CHECK |  |  |
| public.profile_approval_log | 2200_22208_3_not_null | CHECK |  |  |
| public.profile_approval_log | fk_profile_approval_log_profile_id | FOREIGN KEY | profile_id | public.profiles.id |
| public.profile_approval_log | profile_approval_log_pkey | PRIMARY KEY | id | public.profile_approval_log.id |
| public.profile_bookmarks | 2200_22215_1_not_null | CHECK |  |  |
| public.profile_bookmarks | 2200_22215_2_not_null | CHECK |  |  |
| public.profile_bookmarks | 2200_22215_3_not_null | CHECK |  |  |
| public.profile_bookmarks | 2200_22215_5_not_null | CHECK |  |  |
| public.profile_bookmarks | profile_bookmarks_pkey | PRIMARY KEY | id | public.profile_bookmarks.id |
| public.profile_bookmarks | profile_bookmarks_profile_id_fkey | FOREIGN KEY | profile_id | public.profiles.id |
| public.profile_bookmarks | profile_bookmarks_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.profile_bookmarks | profile_bookmarks_user_id_profile_id_key | UNIQUE | user_id | public.profile_bookmarks.profile_id |
| public.profile_bookmarks | profile_bookmarks_user_id_profile_id_key | UNIQUE | profile_id | public.profile_bookmarks.profile_id |
| public.profile_bookmarks | profile_bookmarks_user_id_profile_id_key | UNIQUE | user_id | public.profile_bookmarks.user_id |
| public.profile_bookmarks | profile_bookmarks_user_id_profile_id_key | UNIQUE | profile_id | public.profile_bookmarks.user_id |
| public.profile_degrees | 2200_22223_1_not_null | CHECK |  |  |
| public.profile_degrees | 2200_22223_2_not_null | CHECK |  |  |
| public.profile_degrees | 2200_22223_3_not_null | CHECK |  |  |
| public.profile_degrees | 2200_22223_6_not_null | CHECK |  |  |
| public.profile_degrees | 2200_22223_7_not_null | CHECK |  |  |
| public.profile_degrees | 2200_22223_8_not_null | CHECK |  |  |
| public.profile_degrees | chk_special_courses_program | CHECK |  | public.profile_degrees.program_name |
| public.profile_degrees | chk_special_courses_program | CHECK |  | public.profile_degrees.degree_code |
| public.profile_degrees | prevent_invalid_special_courses | CHECK |  | public.profile_degrees.program_name |
| public.profile_degrees | prevent_invalid_special_courses | CHECK |  | public.profile_degrees.degree_code |
| public.profile_degrees | profile_degrees_pkey | PRIMARY KEY | id | public.profile_degrees.id |
| public.profile_degrees | profile_degrees_profile_id_fkey | FOREIGN KEY | profile_id | public.profiles.id |
| public.profile_field_templates | 2200_22244_10_not_null | CHECK |  |  |
| public.profile_field_templates | 2200_22244_11_not_null | CHECK |  |  |
| public.profile_field_templates | 2200_22244_12_not_null | CHECK |  |  |
| public.profile_field_templates | 2200_22244_13_not_null | CHECK |  |  |
| public.profile_field_templates | 2200_22244_14_not_null | CHECK |  |  |
| public.profile_field_templates | 2200_22244_15_not_null | CHECK |  |  |
| public.profile_field_templates | 2200_22244_18_not_null | CHECK |  |  |
| public.profile_field_templates | 2200_22244_1_not_null | CHECK |  |  |
| public.profile_field_templates | 2200_22244_20_not_null | CHECK |  |  |
| public.profile_field_templates | 2200_22244_21_not_null | CHECK |  |  |
| public.profile_field_templates | 2200_22244_2_not_null | CHECK |  |  |
| public.profile_field_templates | 2200_22244_3_not_null | CHECK |  |  |
| public.profile_field_templates | 2200_22244_4_not_null | CHECK |  |  |
| public.profile_field_templates | 2200_22244_5_not_null | CHECK |  |  |
| public.profile_field_templates | 2200_22244_6_not_null | CHECK |  |  |
| public.profile_field_templates | 2200_22244_9_not_null | CHECK |  |  |
| public.profile_field_templates | profile_field_templates_discipline_field_key_key | UNIQUE | discipline | public.profile_field_templates.field_key |
| public.profile_field_templates | profile_field_templates_discipline_field_key_key | UNIQUE | field_key | public.profile_field_templates.discipline |
| public.profile_field_templates | profile_field_templates_discipline_field_key_key | UNIQUE | discipline | public.profile_field_templates.discipline |
| public.profile_field_templates | profile_field_templates_discipline_field_key_key | UNIQUE | field_key | public.profile_field_templates.field_key |
| public.profile_field_templates | profile_field_templates_field_type_check | CHECK |  | public.profile_field_templates.field_type |
| public.profile_field_templates | profile_field_templates_pkey | PRIMARY KEY | id | public.profile_field_templates.id |
| public.profile_field_templates | profile_field_templates_status_check | CHECK |  | public.profile_field_templates.status |
| public.profile_field_templates | profile_field_templates_template_key_key | UNIQUE | template_key | public.profile_field_templates.template_key |
| public.profile_views | 2200_22266_1_not_null | CHECK |  |  |
| public.profile_views | 2200_22266_2_not_null | CHECK |  |  |
| public.profile_views | 2200_22266_3_not_null | CHECK |  |  |
| public.profile_views | 2200_22266_5_not_null | CHECK |  |  |
| public.profile_views | fk_profile_views_viewer_id | FOREIGN KEY | viewer_id | public.profiles.id |
| public.profile_views | profile_views_pkey | PRIMARY KEY | id | public.profile_views.id |
| public.profile_views | profile_views_viewed_id_fkey | FOREIGN KEY | viewed_id | public.profiles.id |
| public.profile_views | profile_views_viewer_id_fkey | FOREIGN KEY | viewer_id |  |
| public.profiles | 2200_19023_110_not_null | CHECK |  |  |
| public.profiles | 2200_19023_138_not_null | CHECK |  |  |
| public.profiles | 2200_19023_144_not_null | CHECK |  |  |
| public.profiles | 2200_19023_1_not_null | CHECK |  |  |
| public.profiles | 2200_19023_2_not_null | CHECK |  |  |
| public.profiles | 2200_19023_42_not_null | CHECK |  |  |
| public.profiles | 2200_19023_63_not_null | CHECK |  |  |
| public.profiles | 2200_19023_82_not_null | CHECK |  |  |
| public.profiles | 2200_19023_85_not_null | CHECK |  |  |
| public.profiles | 2200_19023_95_not_null | CHECK |  |  |
| public.profiles | 2200_19023_96_not_null | CHECK |  |  |
| public.profiles | approval_status_valid | CHECK |  | public.profiles.approval_status |
| public.profiles | avatar_source_valid | CHECK |  | public.profiles.avatar_source |
| public.profiles | chk_alumni_degree_program | CHECK |  | public.profiles.degree_program |
| public.profiles | chk_alumni_degree_program | CHECK |  | public.profiles.role |
| public.profiles | chk_alumni_graduation_year | CHECK |  | public.profiles.graduation_year |
| public.profiles | chk_alumni_graduation_year | CHECK |  | public.profiles.expected_graduation_year |
| public.profiles | chk_alumni_graduation_year | CHECK |  | public.profiles.role |
| public.profiles | chk_avatar_url_format | CHECK |  | public.profiles.avatar_url |
| public.profiles | chk_avatar_url_length | CHECK |  | public.profiles.avatar_url |
| public.profiles | chk_email_lower | CHECK |  | public.profiles.email |
| public.profiles | chk_email_not_co | CHECK |  | public.profiles.email |
| public.profiles | chk_first_name_fmt | CHECK |  | public.profiles.first_name |
| public.profiles | chk_last_name_fmt | CHECK |  | public.profiles.last_name |
| public.profiles | chk_phone_e164 | CHECK |  | public.profiles.phone |
| public.profiles | chk_profiles_expected_grad_year_range | CHECK |  | public.profiles.expected_graduation_year |
| public.profiles | ck_profiles_achievements_array | CHECK |  | public.profiles.achievements |
| public.profiles | ck_profiles_interests_array | CHECK |  | public.profiles.interests |
| public.profiles | ck_profiles_is_approved_consistent | CHECK |  | public.profiles.is_approved |
| public.profiles | ck_profiles_is_approved_consistent | CHECK |  | public.profiles.approval_status |
| public.profiles | ck_profiles_skills_array | CHECK |  | public.profiles.skills |
| public.profiles | ck_profiles_social_links_object | CHECK |  | public.profiles.social_links |
| public.profiles | fk_profiles_degree_program | FOREIGN KEY | degree_program | public.degree_programs.code |
| public.profiles | profiles_admin_notes_length_check | CHECK |  | public.profiles.admin_notes |
| public.profiles | profiles_alumni_verification_status_check | CHECK |  | public.profiles.alumni_verification_status |
| public.profiles | profiles_calendar_sync_provider_check | CHECK |  | public.profiles.calendar_sync_provider |
| public.profiles | profiles_check_max_mentees | CHECK |  | public.profiles.max_mentees |
| public.profiles | profiles_degree_fk | FOREIGN KEY | degree_code | public.degrees.code |
| public.profiles | profiles_deleted_by_fkey | FOREIGN KEY | deleted_by | public.profiles.id |
| public.profiles | profiles_department_fk | FOREIGN KEY | department_id | public.departments.id |
| public.profiles | profiles_digest_preference_check | CHECK |  | public.profiles.digest_preference |
| public.profiles | profiles_mentee_status_check | CHECK |  | public.profiles.mentee_status |
| public.profiles | profiles_mentor_status_check | CHECK |  | public.profiles.mentor_status |
| public.profiles | profiles_phone_ck | CHECK |  | public.profiles.phone |
| public.profiles | profiles_pkey | PRIMARY KEY | id | public.profiles.id |
| public.profiles | profiles_plan_check | CHECK |  | public.profiles.plan |
| public.profiles | profiles_profile_completion_percentage_check | CHECK |  | public.profiles.profile_completion_percentage |
| public.profiles | profiles_role_check | CHECK |  | public.profiles.role |
| public.profiles | profiles_verification_reviewed_by_fkey | FOREIGN KEY | verification_reviewed_by | public.profiles.id |
| public.programs | 2200_22274_1_not_null | CHECK |  |  |
| public.programs | 2200_22274_2_not_null | CHECK |  |  |
| public.programs | 2200_22274_3_not_null | CHECK |  |  |
| public.programs | 2200_22274_5_not_null | CHECK |  |  |
| public.programs | programs_name_key | UNIQUE | name | public.programs.name |
| public.programs | programs_pkey | PRIMARY KEY | id | public.programs.id |
| public.push_mock_outbox | 2200_22298_1_not_null | CHECK |  |  |
| public.push_mock_outbox | 2200_22298_6_not_null | CHECK |  |  |
| public.push_mock_outbox | 2200_22298_7_not_null | CHECK |  |  |
| public.push_mock_outbox | push_mock_outbox_pkey | PRIMARY KEY | id | public.push_mock_outbox.id |
| public.push_mock_outbox | push_mock_outbox_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.push_tokens | 2200_22306_1_not_null | CHECK |  |  |
| public.push_tokens | 2200_22306_2_not_null | CHECK |  |  |
| public.push_tokens | 2200_22306_3_not_null | CHECK |  |  |
| public.push_tokens | 2200_22306_4_not_null | CHECK |  |  |
| public.push_tokens | 2200_22306_5_not_null | CHECK |  |  |
| public.push_tokens | 2200_22306_6_not_null | CHECK |  |  |
| public.push_tokens | 2200_22306_7_not_null | CHECK |  |  |
| public.push_tokens | push_tokens_pkey | PRIMARY KEY | id | public.push_tokens.id |
| public.push_tokens | push_tokens_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.rate_limit_buckets | 2200_22316_1_not_null | CHECK |  |  |
| public.rate_limit_buckets | 2200_22316_2_not_null | CHECK |  |  |
| public.rate_limit_buckets | 2200_22316_3_not_null | CHECK |  |  |
| public.rate_limit_buckets | 2200_22316_4_not_null | CHECK |  |  |
| public.rate_limit_buckets | 2200_22316_5_not_null | CHECK |  |  |
| public.rate_limit_buckets | 2200_22316_6_not_null | CHECK |  |  |
| public.rate_limit_buckets | rate_limit_buckets_pkey | PRIMARY KEY | id | public.rate_limit_buckets.id |
| public.rate_limit_buckets | rate_limit_buckets_user_id_action_key | UNIQUE | user_id | public.rate_limit_buckets.user_id |
| public.rate_limit_buckets | rate_limit_buckets_user_id_action_key | UNIQUE | user_id | public.rate_limit_buckets.action |
| public.rate_limit_buckets | rate_limit_buckets_user_id_action_key | UNIQUE | action | public.rate_limit_buckets.action |
| public.rate_limit_buckets | rate_limit_buckets_user_id_action_key | UNIQUE | action | public.rate_limit_buckets.user_id |
| public.rate_limit_buckets | rate_limit_buckets_user_id_fkey | FOREIGN KEY | user_id |  |
| public.registration_rate_limits | 2200_22325_1_not_null | CHECK |  |  |
| public.registration_rate_limits | 2200_22325_2_not_null | CHECK |  |  |
| public.registration_rate_limits | registration_rate_limits_pkey | PRIMARY KEY | ip_address | public.registration_rate_limits.email_lower |
| public.registration_rate_limits | registration_rate_limits_pkey | PRIMARY KEY | email_lower | public.registration_rate_limits.ip_address |
| public.registration_rate_limits | registration_rate_limits_pkey | PRIMARY KEY | ip_address | public.registration_rate_limits.ip_address |
| public.registration_rate_limits | registration_rate_limits_pkey | PRIMARY KEY | email_lower | public.registration_rate_limits.email_lower |
| public.reported_messages_archived | 2200_22333_10_not_null | CHECK |  |  |
| public.reported_messages_archived | 2200_22333_11_not_null | CHECK |  |  |
| public.reported_messages_archived | 2200_22333_1_not_null | CHECK |  |  |
| public.reported_messages_archived | 2200_22333_2_not_null | CHECK |  |  |
| public.reported_messages_archived | 2200_22333_3_not_null | CHECK |  |  |
| public.reported_messages_archived | 2200_22333_4_not_null | CHECK |  |  |
| public.reported_messages_archived | 2200_22333_5_not_null | CHECK |  |  |
| public.reported_messages_archived | 2200_22333_7_not_null | CHECK |  |  |
| public.reported_messages_archived | reported_messages_message_id_fkey | FOREIGN KEY | message_id | public.dm_messages.id |
| public.reported_messages_archived | reported_messages_pkey | PRIMARY KEY | id | public.reported_messages_archived.id |
| public.reported_messages_archived | reported_messages_reporter_id_fkey | FOREIGN KEY | reporter_id | public.profiles.id |
| public.reported_messages_archived | reported_messages_resolved_by_fkey | FOREIGN KEY | resolved_by | public.profiles.id |
| public.reported_messages_archived | reported_messages_status_check | CHECK |  | public.reported_messages_archived.status |
| public.reported_messages_archived | reported_messages_thread_id_fkey | FOREIGN KEY | thread_id | public.dm_threads.id |
| public.reports | 2200_22343_11_not_null | CHECK |  |  |
| public.reports | 2200_22343_16_not_null | CHECK |  |  |
| public.reports | 2200_22343_17_not_null | CHECK |  |  |
| public.reports | 2200_22343_18_not_null | CHECK |  |  |
| public.reports | 2200_22343_1_not_null | CHECK |  |  |
| public.reports | 2200_22343_2_not_null | CHECK |  |  |
| public.reports | 2200_22343_3_not_null | CHECK |  |  |
| public.reports | 2200_22343_6_not_null | CHECK |  |  |
| public.reports | 2200_22343_8_not_null | CHECK |  |  |
| public.reports | reports_at_most_one_content_target | CHECK |  | public.reports.group_post_id |
| public.reports | reports_at_most_one_content_target | CHECK |  | public.reports.dm_message_id |
| public.reports | reports_dm_message_id_fkey | FOREIGN KEY | dm_message_id | public.dm_messages.id |
| public.reports | reports_group_id_fkey | FOREIGN KEY | group_id | public.groups.id |
| public.reports | reports_group_post_id_fkey | FOREIGN KEY | group_post_id | public.group_posts.id |
| public.reports | reports_pkey | PRIMARY KEY | id | public.reports.id |
| public.reports | reports_reporter_id_fkey | FOREIGN KEY | reporter_id | public.profiles.id |
| public.reports | reports_resolution_check | CHECK |  | public.reports.resolution |
| public.reports | reports_resolved_by_fkey | FOREIGN KEY | resolved_by | public.profiles.id |
| public.reports | reports_source_check | CHECK |  | public.reports.source |
| public.reports | reports_source_dm_has_message | CHECK |  | public.reports.source |
| public.reports | reports_source_dm_has_message | CHECK |  | public.reports.dm_message_id |
| public.reports | reports_source_group_post_has_group | CHECK |  | public.reports.group_id |
| public.reports | reports_source_group_post_has_group | CHECK |  | public.reports.source |
| public.reports | reports_source_group_post_has_post | CHECK |  | public.reports.source |
| public.reports | reports_source_group_post_has_post | CHECK |  | public.reports.group_post_id |
| public.reports | reports_source_profile_has_no_content | CHECK |  | public.reports.source |
| public.reports | reports_source_profile_has_no_content | CHECK |  | public.reports.dm_message_id |
| public.reports | reports_source_profile_has_no_content | CHECK |  | public.reports.group_post_id |
| public.reports | reports_status_check | CHECK |  | public.reports.status |
| public.reports | reports_target_user_id_fkey | FOREIGN KEY | target_user_id | public.profiles.id |
| public.resources | 2200_22361_1_not_null | CHECK |  |  |
| public.resources | 2200_22361_2_not_null | CHECK |  |  |
| public.resources | 2200_22361_3_not_null | CHECK |  |  |
| public.resources | 2200_22361_6_not_null | CHECK |  |  |
| public.resources | 2200_22361_8_not_null | CHECK |  |  |
| public.resources | 2200_22361_9_not_null | CHECK |  |  |
| public.resources | resources_created_by_fkey | FOREIGN KEY | created_by |  |
| public.resources | resources_pkey | PRIMARY KEY | id | public.resources.id |
| public.resume_profiles | 2200_22370_1_not_null | CHECK |  |  |
| public.resume_profiles | 2200_22370_2_not_null | CHECK |  |  |
| public.resume_profiles | fk_resume_profiles_user_id | FOREIGN KEY | user_id | public.profiles.id |
| public.resume_profiles | resume_profiles_pkey | PRIMARY KEY | id | public.resume_profiles.id |
| public.resume_profiles | resume_profiles_user_id_fkey | FOREIGN KEY | user_id |  |
| public.resume_profiles | resume_profiles_user_id_key | UNIQUE | user_id | public.resume_profiles.user_id |
| public.retention_policies | 2200_22381_1_not_null | CHECK |  |  |
| public.retention_policies | 2200_22381_2_not_null | CHECK |  |  |
| public.retention_policies | 2200_22381_3_not_null | CHECK |  |  |
| public.retention_policies | 2200_22381_4_not_null | CHECK |  |  |
| public.retention_policies | 2200_22381_6_not_null | CHECK |  |  |
| public.retention_policies | 2200_22381_7_not_null | CHECK |  |  |
| public.retention_policies | 2200_22381_8_not_null | CHECK |  |  |
| public.retention_policies | retention_policies_module_key | UNIQUE | module | public.retention_policies.module |
| public.retention_policies | retention_policies_pkey | PRIMARY KEY | id | public.retention_policies.id |
| public.revoked_sessions | 2200_22390_1_not_null | CHECK |  |  |
| public.revoked_sessions | 2200_22390_2_not_null | CHECK |  |  |
| public.revoked_sessions | 2200_22390_3_not_null | CHECK |  |  |
| public.revoked_sessions | 2200_22390_4_not_null | CHECK |  |  |
| public.revoked_sessions | fk_revoked_sessions_user_id | FOREIGN KEY | user_id | public.profiles.id |
| public.revoked_sessions | revoked_sessions_pkey | PRIMARY KEY | id | public.revoked_sessions.id |
| public.revoked_sessions | revoked_sessions_user_id_fkey | FOREIGN KEY | user_id |  |
| public.role_permissions | 2200_22395_1_not_null | CHECK |  |  |
| public.role_permissions | 2200_22395_2_not_null | CHECK |  |  |
| public.role_permissions | 2200_22395_3_not_null | CHECK |  |  |
| public.role_permissions | role_permissions_permission_id_fkey | FOREIGN KEY | permission_id | public.permissions.id |
| public.role_permissions | role_permissions_pkey | PRIMARY KEY | role_id | public.role_permissions.role_id |
| public.role_permissions | role_permissions_pkey | PRIMARY KEY | permission_id | public.role_permissions.permission_id |
| public.role_permissions | role_permissions_pkey | PRIMARY KEY | role_id | public.role_permissions.permission_id |
| public.role_permissions | role_permissions_pkey | PRIMARY KEY | permission_id | public.role_permissions.role_id |
| public.roles | 2200_22399_1_not_null | CHECK |  |  |
| public.roles | 2200_22399_2_not_null | CHECK |  |  |
| public.roles | 2200_22399_4_not_null | CHECK |  |  |
| public.roles | roles_name_key | UNIQUE | name | public.roles.name |
| public.roles | roles_pkey | PRIMARY KEY | id | public.roles.id |
| public.security_question_attempts | 2200_22408_1_not_null | CHECK |  |  |
| public.security_question_attempts | 2200_22408_2_not_null | CHECK |  |  |
| public.security_question_attempts | 2200_22408_4_not_null | CHECK |  |  |
| public.security_question_attempts | 2200_22408_5_not_null | CHECK |  |  |
| public.security_question_attempts | 2200_22408_6_not_null | CHECK |  |  |
| public.security_question_attempts | security_question_attempts_attempt_type_check | CHECK |  | public.security_question_attempts.attempt_type |
| public.security_question_attempts | security_question_attempts_pkey | PRIMARY KEY | id | public.security_question_attempts.id |
| public.security_questions | 2200_22417_1_not_null | CHECK |  |  |
| public.security_questions | 2200_22417_2_not_null | CHECK |  |  |
| public.security_questions | 2200_22417_3_not_null | CHECK |  |  |
| public.security_questions | 2200_22417_4_not_null | CHECK |  |  |
| public.security_questions | 2200_22417_5_not_null | CHECK |  |  |
| public.security_questions | 2200_22417_6_not_null | CHECK |  |  |
| public.security_questions | security_questions_pkey | PRIMARY KEY | id | public.security_questions.id |
| public.security_questions | security_questions_profile_id_fkey | FOREIGN KEY | profile_id | public.profiles.id |
| public.security_questions | uq_security_question_profile | UNIQUE | profile_id | public.security_questions.profile_id |
| public.sessions_history | 2200_22426_1_not_null | CHECK |  |  |
| public.sessions_history | 2200_22426_20_not_null | CHECK |  |  |
| public.sessions_history | 2200_22426_2_not_null | CHECK |  |  |
| public.sessions_history | 2200_22426_3_not_null | CHECK |  |  |
| public.sessions_history | 2200_22426_4_not_null | CHECK |  |  |
| public.sessions_history | 2200_22426_5_not_null | CHECK |  |  |
| public.sessions_history | 2200_22426_6_not_null | CHECK |  |  |
| public.sessions_history | 2200_22426_9_not_null | CHECK |  |  |
| public.sessions_history | sessions_history_completed_by_fkey | FOREIGN KEY | completed_by | public.profiles.id |
| public.sessions_history | sessions_history_mentee_id_fkey | FOREIGN KEY | mentee_id | public.profiles.id |
| public.sessions_history | sessions_history_mentee_rating_check | CHECK |  | public.sessions_history.mentee_rating |
| public.sessions_history | sessions_history_mentor_id_fkey | FOREIGN KEY | mentor_id | public.profiles.id |
| public.sessions_history | sessions_history_mentor_rating_check | CHECK |  | public.sessions_history.mentor_rating |
| public.sessions_history | sessions_history_mentorship_request_id_fkey | FOREIGN KEY | mentorship_request_id | public.mentorship_requests.id |
| public.sessions_history | sessions_history_pkey | PRIMARY KEY | id | public.sessions_history.id |
| public.sessions_history | sessions_history_session_status_check | CHECK |  | public.sessions_history.session_status |
| public.smtp_settings | 2200_22439_1_not_null | CHECK |  |  |
| public.smtp_settings | 2200_22439_2_not_null | CHECK |  |  |
| public.smtp_settings | 2200_22439_9_not_null | CHECK |  |  |
| public.smtp_settings | smtp_settings_created_by_fkey | FOREIGN KEY | created_by | public.profiles.id |
| public.smtp_settings | smtp_settings_pkey | PRIMARY KEY | id | public.smtp_settings.id |
| public.smtp_settings | smtp_settings_provider_name_check | CHECK |  | public.smtp_settings.provider_name |
| public.social_links | 2200_22453_1_not_null | CHECK |  |  |
| public.social_links | 2200_22453_3_not_null | CHECK |  |  |
| public.social_links | 2200_22453_4_not_null | CHECK |  |  |
| public.social_links | social_links_pkey | PRIMARY KEY | id | public.social_links.id |
| public.social_links | social_links_profile_id_fkey | FOREIGN KEY | profile_id | public.profiles.id |
| public.social_links | social_links_profile_id_type_key | UNIQUE | profile_id | public.social_links.type |
| public.social_links | social_links_profile_id_type_key | UNIQUE | type | public.social_links.type |
| public.social_links | social_links_profile_id_type_key | UNIQUE | profile_id | public.social_links.profile_id |
| public.social_links | social_links_profile_id_type_key | UNIQUE | type | public.social_links.profile_id |
| public.sso_provider_configs | 2200_22459_10_not_null | CHECK |  |  |
| public.sso_provider_configs | 2200_22459_1_not_null | CHECK |  |  |
| public.sso_provider_configs | 2200_22459_2_not_null | CHECK |  |  |
| public.sso_provider_configs | 2200_22459_3_not_null | CHECK |  |  |
| public.sso_provider_configs | 2200_22459_7_not_null | CHECK |  |  |
| public.sso_provider_configs | 2200_22459_8_not_null | CHECK |  |  |
| public.sso_provider_configs | 2200_22459_9_not_null | CHECK |  |  |
| public.sso_provider_configs | sso_provider_configs_pkey | PRIMARY KEY | id | public.sso_provider_configs.id |
| public.sso_provider_configs | sso_provider_configs_protocol_check | CHECK |  | public.sso_provider_configs.protocol |
| public.student_placement_profiles | 2200_22470_1_not_null | CHECK |  |  |
| public.student_placement_profiles | 2200_22470_2_not_null | CHECK |  |  |
| public.student_placement_profiles | 2200_22470_7_not_null | CHECK |  |  |
| public.student_placement_profiles | 2200_22470_8_not_null | CHECK |  |  |
| public.student_placement_profiles | student_placement_profiles_backlog_status_check | CHECK |  | public.student_placement_profiles.backlog_status |
| public.student_placement_profiles | student_placement_profiles_cgpa_check | CHECK |  | public.student_placement_profiles.cgpa |
| public.student_placement_profiles | student_placement_profiles_pkey | PRIMARY KEY | id | public.student_placement_profiles.id |
| public.student_placement_profiles | student_placement_profiles_profile_id_fkey | FOREIGN KEY | profile_id | public.profiles.id |
| public.student_placement_profiles | student_placement_profiles_profile_id_key | UNIQUE | profile_id | public.student_placement_profiles.profile_id |
| public.sub_processors | 2200_22484_10_not_null | CHECK |  |  |
| public.sub_processors | 2200_22484_1_not_null | CHECK |  |  |
| public.sub_processors | 2200_22484_2_not_null | CHECK |  |  |
| public.sub_processors | 2200_22484_3_not_null | CHECK |  |  |
| public.sub_processors | 2200_22484_7_not_null | CHECK |  |  |
| public.sub_processors | 2200_22484_8_not_null | CHECK |  |  |
| public.sub_processors | 2200_22484_9_not_null | CHECK |  |  |
| public.sub_processors | sub_processors_pkey | PRIMARY KEY | id | public.sub_processors.id |
| public.support_article_feedback | 2200_22494_1_not_null | CHECK |  |  |
| public.support_article_feedback | 2200_22494_6_not_null | CHECK |  |  |
| public.support_article_feedback | support_article_feedback_article_id_fkey | FOREIGN KEY | article_id | public.support_articles.id |
| public.support_article_feedback | support_article_feedback_pkey | PRIMARY KEY | id | public.support_article_feedback.id |
| public.support_article_feedback | support_article_feedback_rating_check | CHECK |  | public.support_article_feedback.rating |
| public.support_article_feedback | support_article_feedback_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.support_articles | 2200_22502_10_not_null | CHECK |  |  |
| public.support_articles | 2200_22502_13_not_null | CHECK |  |  |
| public.support_articles | 2200_22502_14_not_null | CHECK |  |  |
| public.support_articles | 2200_22502_1_not_null | CHECK |  |  |
| public.support_articles | 2200_22502_2_not_null | CHECK |  |  |
| public.support_articles | 2200_22502_3_not_null | CHECK |  |  |
| public.support_articles | 2200_22502_4_not_null | CHECK |  |  |
| public.support_articles | 2200_22502_6_not_null | CHECK |  |  |
| public.support_articles | 2200_22502_7_not_null | CHECK |  |  |
| public.support_articles | 2200_22502_9_not_null | CHECK |  |  |
| public.support_articles | support_articles_created_by_fkey | FOREIGN KEY | created_by | public.profiles.id |
| public.support_articles | support_articles_pkey | PRIMARY KEY | id | public.support_articles.id |
| public.support_articles | support_articles_slug_key | UNIQUE | slug | public.support_articles.slug |
| public.support_articles | support_articles_updated_by_fkey | FOREIGN KEY | updated_by | public.profiles.id |
| public.support_search_logs | 2200_20308_10_not_null | CHECK |  |  |
| public.support_search_logs | 2200_20308_1_not_null | CHECK |  |  |
| public.support_search_logs | 2200_20308_8_not_null | CHECK |  |  |
| public.support_search_logs | support_search_logs_clicked_article_id_fkey | FOREIGN KEY | clicked_article_id | public.support_articles.id |
| public.support_search_logs | support_search_logs_pkey | PRIMARY KEY | id | public.support_search_logs.id |
| public.support_search_logs | support_search_logs_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.support_ticket_messages | 2200_18965_1_not_null | CHECK |  |  |
| public.support_ticket_messages | 2200_18965_2_not_null | CHECK |  |  |
| public.support_ticket_messages | 2200_18965_4_not_null | CHECK |  |  |
| public.support_ticket_messages | 2200_18965_5_not_null | CHECK |  |  |
| public.support_ticket_messages | 2200_18965_6_not_null | CHECK |  |  |
| public.support_ticket_messages | 2200_18965_7_not_null | CHECK |  |  |
| public.support_ticket_messages | 2200_18965_8_not_null | CHECK |  |  |
| public.support_ticket_messages | support_ticket_messages_pkey | PRIMARY KEY | id | public.support_ticket_messages.id |
| public.support_ticket_messages | support_ticket_messages_sender_id_fkey | FOREIGN KEY | sender_id | public.profiles.id |
| public.support_ticket_messages | support_ticket_messages_sender_role_check | CHECK |  | public.support_ticket_messages.sender_role |
| public.support_ticket_messages | support_ticket_messages_ticket_id_fkey | FOREIGN KEY | ticket_id | public.support_tickets.id |
| public.support_ticket_status_history | 2200_22517_1_not_null | CHECK |  |  |
| public.support_ticket_status_history | 2200_22517_2_not_null | CHECK |  |  |
| public.support_ticket_status_history | 2200_22517_5_not_null | CHECK |  |  |
| public.support_ticket_status_history | 2200_22517_7_not_null | CHECK |  |  |
| public.support_ticket_status_history | support_ticket_status_history_changed_by_fkey | FOREIGN KEY | changed_by | public.profiles.id |
| public.support_ticket_status_history | support_ticket_status_history_new_status_check | CHECK |  | public.support_ticket_status_history.new_status |
| public.support_ticket_status_history | support_ticket_status_history_pkey | PRIMARY KEY | id | public.support_ticket_status_history.id |
| public.support_ticket_status_history | support_ticket_status_history_ticket_id_fkey | FOREIGN KEY | ticket_id | public.support_tickets.id |
| public.support_tickets | 2200_18979_10_not_null | CHECK |  |  |
| public.support_tickets | 2200_18979_11_not_null | CHECK |  |  |
| public.support_tickets | 2200_18979_13_not_null | CHECK |  |  |
| public.support_tickets | 2200_18979_14_not_null | CHECK |  |  |
| public.support_tickets | 2200_18979_18_not_null | CHECK |  |  |
| public.support_tickets | 2200_18979_19_not_null | CHECK |  |  |
| public.support_tickets | 2200_18979_1_not_null | CHECK |  |  |
| public.support_tickets | 2200_18979_21_not_null | CHECK |  |  |
| public.support_tickets | 2200_18979_2_not_null | CHECK |  |  |
| public.support_tickets | 2200_18979_4_not_null | CHECK |  |  |
| public.support_tickets | 2200_18979_5_not_null | CHECK |  |  |
| public.support_tickets | 2200_18979_6_not_null | CHECK |  |  |
| public.support_tickets | 2200_18979_8_not_null | CHECK |  |  |
| public.support_tickets | 2200_18979_9_not_null | CHECK |  |  |
| public.support_tickets | support_tickets_assigned_to_fkey | FOREIGN KEY | assigned_to | public.profiles.id |
| public.support_tickets | support_tickets_legacy_feedback_id_fkey | FOREIGN KEY | legacy_feedback_id | public.user_feedback_archived.id |
| public.support_tickets | support_tickets_legacy_feedback_id_key | UNIQUE | legacy_feedback_id | public.support_tickets.legacy_feedback_id |
| public.support_tickets | support_tickets_pkey | PRIMARY KEY | id | public.support_tickets.id |
| public.support_tickets | support_tickets_severity_check | CHECK |  | public.support_tickets.severity |
| public.support_tickets | support_tickets_status_check | CHECK |  | public.support_tickets.status |
| public.support_tickets | support_tickets_ticket_number_key | UNIQUE | ticket_number | public.support_tickets.ticket_number |
| public.support_tickets | support_tickets_ticket_type_check | CHECK |  | public.support_tickets.ticket_type |
| public.support_tickets | support_tickets_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.system_alerts | 2200_22525_10_not_null | CHECK |  |  |
| public.system_alerts | 2200_22525_11_not_null | CHECK |  |  |
| public.system_alerts | 2200_22525_1_not_null | CHECK |  |  |
| public.system_alerts | 2200_22525_2_not_null | CHECK |  |  |
| public.system_alerts | 2200_22525_3_not_null | CHECK |  |  |
| public.system_alerts | 2200_22525_4_not_null | CHECK |  |  |
| public.system_alerts | system_alerts_pkey | PRIMARY KEY | id | public.system_alerts.id |
| public.system_alerts | system_alerts_resolved_by_fkey | FOREIGN KEY | resolved_by | public.profiles.id |
| public.system_analytics | 2200_22536_1_not_null | CHECK |  |  |
| public.system_analytics | 2200_22536_2_not_null | CHECK |  |  |
| public.system_analytics | 2200_22536_7_not_null | CHECK |  |  |
| public.system_analytics | 2200_22536_8_not_null | CHECK |  |  |
| public.system_analytics | system_analytics_pkey | PRIMARY KEY | id | public.system_analytics.id |
| public.telegram_verification_tokens | 2200_22545_1_not_null | CHECK |  |  |
| public.telegram_verification_tokens | 2200_22545_2_not_null | CHECK |  |  |
| public.telegram_verification_tokens | telegram_verification_tokens_pkey | PRIMARY KEY | token | public.telegram_verification_tokens.token |
| public.telegram_verification_tokens | telegram_verification_tokens_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.template_approvals | 2200_22551_1_not_null | CHECK |  |  |
| public.template_approvals | template_approvals_approved_by_fkey | FOREIGN KEY | approved_by | public.profiles.id |
| public.template_approvals | template_approvals_pkey | PRIMARY KEY | id | public.template_approvals.id |
| public.template_approvals | template_approvals_requested_by_fkey | FOREIGN KEY | requested_by | public.profiles.id |
| public.template_approvals | template_approvals_status_check | CHECK |  | public.template_approvals.status |
| public.template_approvals | template_approvals_template_id_fkey | FOREIGN KEY | template_id | public.email_templates.id |
| public.template_pack_items | 2200_22560_1_not_null | CHECK |  |  |
| public.template_pack_items | 2200_22560_2_not_null | CHECK |  |  |
| public.template_pack_items | 2200_22560_3_not_null | CHECK |  |  |
| public.template_pack_items | 2200_22560_4_not_null | CHECK |  |  |
| public.template_pack_items | 2200_22560_5_not_null | CHECK |  |  |
| public.template_pack_items | template_pack_items_item_type_check | CHECK |  | public.template_pack_items.item_type |
| public.template_pack_items | template_pack_items_pack_id_fkey | FOREIGN KEY | pack_id | public.template_packs.id |
| public.template_pack_items | template_pack_items_pack_id_item_type_item_id_key | UNIQUE | item_type | public.template_pack_items.item_id |
| public.template_pack_items | template_pack_items_pack_id_item_type_item_id_key | UNIQUE | pack_id | public.template_pack_items.item_type |
| public.template_pack_items | template_pack_items_pack_id_item_type_item_id_key | UNIQUE | item_type | public.template_pack_items.item_type |
| public.template_pack_items | template_pack_items_pack_id_item_type_item_id_key | UNIQUE | item_id | public.template_pack_items.item_type |
| public.template_pack_items | template_pack_items_pack_id_item_type_item_id_key | UNIQUE | pack_id | public.template_pack_items.pack_id |
| public.template_pack_items | template_pack_items_pack_id_item_type_item_id_key | UNIQUE | item_type | public.template_pack_items.pack_id |
| public.template_pack_items | template_pack_items_pack_id_item_type_item_id_key | UNIQUE | item_id | public.template_pack_items.pack_id |
| public.template_pack_items | template_pack_items_pack_id_item_type_item_id_key | UNIQUE | item_id | public.template_pack_items.item_id |
| public.template_pack_items | template_pack_items_pack_id_item_type_item_id_key | UNIQUE | pack_id | public.template_pack_items.item_id |
| public.template_pack_items | template_pack_items_pkey | PRIMARY KEY | id | public.template_pack_items.id |
| public.template_packs | 2200_22568_11_not_null | CHECK |  |  |
| public.template_packs | 2200_22568_13_not_null | CHECK |  |  |
| public.template_packs | 2200_22568_14_not_null | CHECK |  |  |
| public.template_packs | 2200_22568_1_not_null | CHECK |  |  |
| public.template_packs | 2200_22568_2_not_null | CHECK |  |  |
| public.template_packs | 2200_22568_3_not_null | CHECK |  |  |
| public.template_packs | 2200_22568_4_not_null | CHECK |  |  |
| public.template_packs | 2200_22568_6_not_null | CHECK |  |  |
| public.template_packs | 2200_22568_7_not_null | CHECK |  |  |
| public.template_packs | 2200_22568_8_not_null | CHECK |  |  |
| public.template_packs | template_packs_discipline_key | UNIQUE | discipline | public.template_packs.discipline |
| public.template_packs | template_packs_pack_key_key | UNIQUE | pack_key | public.template_packs.pack_key |
| public.template_packs | template_packs_pkey | PRIMARY KEY | id | public.template_packs.id |
| public.template_packs | template_packs_status_check | CHECK |  | public.template_packs.status |
| public.tenant_customizations | 2200_22581_1_not_null | CHECK |  |  |
| public.tenant_customizations | 2200_22581_2_not_null | CHECK |  |  |
| public.tenant_customizations | 2200_22581_3_not_null | CHECK |  |  |
| public.tenant_customizations | 2200_22581_4_not_null | CHECK |  |  |
| public.tenant_customizations | 2200_22581_5_not_null | CHECK |  |  |
| public.tenant_customizations | 2200_22581_6_not_null | CHECK |  |  |
| public.tenant_customizations | 2200_22581_7_not_null | CHECK |  |  |
| public.tenant_customizations | 2200_22581_8_not_null | CHECK |  |  |
| public.tenant_customizations | 2200_22581_9_not_null | CHECK |  |  |
| public.tenant_customizations | tenant_customizations_customization_type_check | CHECK |  | public.tenant_customizations.customization_type |
| public.tenant_customizations | tenant_customizations_pkey | PRIMARY KEY | id | public.tenant_customizations.id |
| public.tenant_customizations | tenant_customizations_tenant_id_customization_type_key_key | UNIQUE | tenant_id | public.tenant_customizations.customization_type |
| public.tenant_customizations | tenant_customizations_tenant_id_customization_type_key_key | UNIQUE | key | public.tenant_customizations.key |
| public.tenant_customizations | tenant_customizations_tenant_id_customization_type_key_key | UNIQUE | key | public.tenant_customizations.tenant_id |
| public.tenant_customizations | tenant_customizations_tenant_id_customization_type_key_key | UNIQUE | tenant_id | public.tenant_customizations.key |
| public.tenant_customizations | tenant_customizations_tenant_id_customization_type_key_key | UNIQUE | customization_type | public.tenant_customizations.key |
| public.tenant_customizations | tenant_customizations_tenant_id_customization_type_key_key | UNIQUE | customization_type | public.tenant_customizations.tenant_id |
| public.tenant_customizations | tenant_customizations_tenant_id_customization_type_key_key | UNIQUE | tenant_id | public.tenant_customizations.tenant_id |
| public.tenant_customizations | tenant_customizations_tenant_id_customization_type_key_key | UNIQUE | key | public.tenant_customizations.customization_type |
| public.tenant_customizations | tenant_customizations_tenant_id_customization_type_key_key | UNIQUE | customization_type | public.tenant_customizations.customization_type |
| public.tenant_customizations | tenant_customizations_tenant_id_fkey | FOREIGN KEY | tenant_id | public.tenants.id |
| public.tenant_entitlements | 2200_22593_10_not_null | CHECK |  |  |
| public.tenant_entitlements | 2200_22593_11_not_null | CHECK |  |  |
| public.tenant_entitlements | 2200_22593_12_not_null | CHECK |  |  |
| public.tenant_entitlements | 2200_22593_1_not_null | CHECK |  |  |
| public.tenant_entitlements | 2200_22593_2_not_null | CHECK |  |  |
| public.tenant_entitlements | 2200_22593_3_not_null | CHECK |  |  |
| public.tenant_entitlements | 2200_22593_4_not_null | CHECK |  |  |
| public.tenant_entitlements | 2200_22593_5_not_null | CHECK |  |  |
| public.tenant_entitlements | 2200_22593_9_not_null | CHECK |  |  |
| public.tenant_entitlements | tenant_entitlements_billing_cycle_check | CHECK |  | public.tenant_entitlements.billing_cycle |
| public.tenant_entitlements | tenant_entitlements_package_id_fkey | FOREIGN KEY | package_id | public.packages.id |
| public.tenant_entitlements | tenant_entitlements_pkey | PRIMARY KEY | id | public.tenant_entitlements.id |
| public.tenant_entitlements | tenant_entitlements_status_check | CHECK |  | public.tenant_entitlements.status |
| public.tenant_entitlements | tenant_entitlements_tenant_id_fkey | FOREIGN KEY | tenant_id | public.tenants.id |
| public.tenant_feature_flags | 2200_22607_1_not_null | CHECK |  |  |
| public.tenant_feature_flags | 2200_22607_2_not_null | CHECK |  |  |
| public.tenant_feature_flags | 2200_22607_3_not_null | CHECK |  |  |
| public.tenant_feature_flags | 2200_22607_4_not_null | CHECK |  |  |
| public.tenant_feature_flags | 2200_22607_5_not_null | CHECK |  |  |
| public.tenant_feature_flags | 2200_22607_6_not_null | CHECK |  |  |
| public.tenant_feature_flags | tenant_feature_flags_pkey | PRIMARY KEY | id | public.tenant_feature_flags.id |
| public.tenant_feature_flags | tenant_feature_flags_tenant_id_fkey | FOREIGN KEY | tenant_id | public.tenants.id |
| public.tenant_feature_flags | tenant_feature_flags_tenant_id_flag_key_key | UNIQUE | flag_key | public.tenant_feature_flags.flag_key |
| public.tenant_feature_flags | tenant_feature_flags_tenant_id_flag_key_key | UNIQUE | tenant_id | public.tenant_feature_flags.flag_key |
| public.tenant_feature_flags | tenant_feature_flags_tenant_id_flag_key_key | UNIQUE | flag_key | public.tenant_feature_flags.tenant_id |
| public.tenant_feature_flags | tenant_feature_flags_tenant_id_flag_key_key | UNIQUE | tenant_id | public.tenant_feature_flags.tenant_id |
| public.tenant_invitations | 2200_19404_11_not_null | CHECK |  |  |
| public.tenant_invitations | 2200_19404_12_not_null | CHECK |  |  |
| public.tenant_invitations | 2200_19404_1_not_null | CHECK |  |  |
| public.tenant_invitations | 2200_19404_2_not_null | CHECK |  |  |
| public.tenant_invitations | 2200_19404_3_not_null | CHECK |  |  |
| public.tenant_invitations | 2200_19404_4_not_null | CHECK |  |  |
| public.tenant_invitations | 2200_19404_5_not_null | CHECK |  |  |
| public.tenant_invitations | 2200_19404_6_not_null | CHECK |  |  |
| public.tenant_invitations | 2200_19404_7_not_null | CHECK |  |  |
| public.tenant_invitations | 2200_19404_8_not_null | CHECK |  |  |
| public.tenant_invitations | 2200_19404_9_not_null | CHECK |  |  |
| public.tenant_invitations | tenant_invitations_invited_by_fkey | FOREIGN KEY | invited_by | public.profiles.id |
| public.tenant_invitations | tenant_invitations_pkey | PRIMARY KEY | id | public.tenant_invitations.id |
| public.tenant_invitations | tenant_invitations_role_check | CHECK |  | public.tenant_invitations.role |
| public.tenant_invitations | tenant_invitations_status_check | CHECK |  | public.tenant_invitations.status |
| public.tenant_invitations | tenant_invitations_tenant_id_email_status_key | UNIQUE | tenant_id | public.tenant_invitations.tenant_id |
| public.tenant_invitations | tenant_invitations_tenant_id_email_status_key | UNIQUE | tenant_id | public.tenant_invitations.status |
| public.tenant_invitations | tenant_invitations_tenant_id_email_status_key | UNIQUE | email | public.tenant_invitations.status |
| public.tenant_invitations | tenant_invitations_tenant_id_email_status_key | UNIQUE | status | public.tenant_invitations.status |
| public.tenant_invitations | tenant_invitations_tenant_id_email_status_key | UNIQUE | status | public.tenant_invitations.tenant_id |
| public.tenant_invitations | tenant_invitations_tenant_id_email_status_key | UNIQUE | email | public.tenant_invitations.tenant_id |
| public.tenant_invitations | tenant_invitations_tenant_id_email_status_key | UNIQUE | tenant_id | public.tenant_invitations.email |
| public.tenant_invitations | tenant_invitations_tenant_id_email_status_key | UNIQUE | email | public.tenant_invitations.email |
| public.tenant_invitations | tenant_invitations_tenant_id_email_status_key | UNIQUE | status | public.tenant_invitations.email |
| public.tenant_invitations | tenant_invitations_tenant_id_fkey | FOREIGN KEY | tenant_id | public.tenants.id |
| public.tenant_invitations | tenant_invitations_token_key | UNIQUE | token | public.tenant_invitations.token |
| public.tenant_memberships | 2200_22616_1_not_null | CHECK |  |  |
| public.tenant_memberships | 2200_22616_2_not_null | CHECK |  |  |
| public.tenant_memberships | 2200_22616_3_not_null | CHECK |  |  |
| public.tenant_memberships | 2200_22616_4_not_null | CHECK |  |  |
| public.tenant_memberships | 2200_22616_5_not_null | CHECK |  |  |
| public.tenant_memberships | 2200_22616_6_not_null | CHECK |  |  |
| public.tenant_memberships | 2200_22616_7_not_null | CHECK |  |  |
| public.tenant_memberships | tenant_memberships_pkey | PRIMARY KEY | id | public.tenant_memberships.id |
| public.tenant_memberships | tenant_memberships_tenant_id_fkey | FOREIGN KEY | tenant_id | public.tenants.id |
| public.tenant_memberships | tenant_memberships_tenant_id_user_id_key | UNIQUE | tenant_id | public.tenant_memberships.tenant_id |
| public.tenant_memberships | tenant_memberships_tenant_id_user_id_key | UNIQUE | user_id | public.tenant_memberships.user_id |
| public.tenant_memberships | tenant_memberships_tenant_id_user_id_key | UNIQUE | user_id | public.tenant_memberships.tenant_id |
| public.tenant_memberships | tenant_memberships_tenant_id_user_id_key | UNIQUE | tenant_id | public.tenant_memberships.user_id |
| public.tenant_memberships | tenant_memberships_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.tenants | 2200_20572_10_not_null | CHECK |  |  |
| public.tenants | 2200_20572_11_not_null | CHECK |  |  |
| public.tenants | 2200_20572_1_not_null | CHECK |  |  |
| public.tenants | 2200_20572_2_not_null | CHECK |  |  |
| public.tenants | 2200_20572_3_not_null | CHECK |  |  |
| public.tenants | 2200_20572_7_not_null | CHECK |  |  |
| public.tenants | 2200_20572_8_not_null | CHECK |  |  |
| public.tenants | 2200_20572_9_not_null | CHECK |  |  |
| public.tenants | tenants_domain_key | UNIQUE | domain | public.tenants.domain |
| public.tenants | tenants_pkey | PRIMARY KEY | id | public.tenants.id |
| public.tenants | tenants_plan_check | CHECK |  | public.tenants.plan |
| public.tenants | tenants_slug_key | UNIQUE | slug | public.tenants.slug |
| public.user_2fa_settings | 2200_22626_1_not_null | CHECK |  |  |
| public.user_2fa_settings | 2200_22626_2_not_null | CHECK |  |  |
| public.user_2fa_settings | 2200_22626_3_not_null | CHECK |  |  |
| public.user_2fa_settings | 2200_22626_4_not_null | CHECK |  |  |
| public.user_2fa_settings | 2200_22626_7_not_null | CHECK |  |  |
| public.user_2fa_settings | 2200_22626_8_not_null | CHECK |  |  |
| public.user_2fa_settings | user_2fa_settings_pkey | PRIMARY KEY | id | public.user_2fa_settings.id |
| public.user_2fa_settings | user_2fa_settings_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.user_2fa_settings | user_2fa_settings_user_id_key | UNIQUE | user_id | public.user_2fa_settings.user_id |
| public.user_activity_logs | 2200_22636_1_not_null | CHECK |  |  |
| public.user_activity_logs | 2200_22636_3_not_null | CHECK |  |  |
| public.user_activity_logs | user_activity_logs_pkey | PRIMARY KEY | id | public.user_activity_logs.id |
| public.user_activity_logs | user_activity_logs_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.user_data_deletion_requests | 2200_22643_1_not_null | CHECK |  |  |
| public.user_data_deletion_requests | 2200_22643_2_not_null | CHECK |  |  |
| public.user_data_deletion_requests | user_data_deletion_requests_pkey | PRIMARY KEY | id | public.user_data_deletion_requests.id |
| public.user_data_deletion_requests | user_data_deletion_requests_status_check | CHECK |  | public.user_data_deletion_requests.status |
| public.user_data_deletion_requests | user_data_deletion_requests_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.user_data_exports | 2200_22653_1_not_null | CHECK |  |  |
| public.user_data_exports | 2200_22653_2_not_null | CHECK |  |  |
| public.user_data_exports | fk_user_data_exports_user_id | FOREIGN KEY | user_id | public.profiles.id |
| public.user_data_exports | user_data_exports_export_status_check | CHECK |  | public.user_data_exports.export_status |
| public.user_data_exports | user_data_exports_pkey | PRIMARY KEY | id | public.user_data_exports.id |
| public.user_data_exports | user_data_exports_status_check | CHECK |  | public.user_data_exports.status |
| public.user_data_exports | user_data_exports_user_id_fkey | FOREIGN KEY | user_id |  |
| public.user_feedback_archived | 2200_22666_1_not_null | CHECK |  |  |
| public.user_feedback_archived | 2200_22666_3_not_null | CHECK |  |  |
| public.user_feedback_archived | 2200_22666_4_not_null | CHECK |  |  |
| public.user_feedback_archived | 2200_22666_5_not_null | CHECK |  |  |
| public.user_feedback_archived | 2200_22666_8_not_null | CHECK |  |  |
| public.user_feedback_archived | user_feedback_pkey | PRIMARY KEY | id | public.user_feedback_archived.id |
| public.user_feedback_archived | user_feedback_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.user_invitations | 2200_22674_11_not_null | CHECK |  |  |
| public.user_invitations | 2200_22674_15_not_null | CHECK |  |  |
| public.user_invitations | 2200_22674_16_not_null | CHECK |  |  |
| public.user_invitations | 2200_22674_1_not_null | CHECK |  |  |
| public.user_invitations | 2200_22674_2_not_null | CHECK |  |  |
| public.user_invitations | 2200_22674_3_not_null | CHECK |  |  |
| public.user_invitations | 2200_22674_4_not_null | CHECK |  |  |
| public.user_invitations | 2200_22674_5_not_null | CHECK |  |  |
| public.user_invitations | 2200_22674_6_not_null | CHECK |  |  |
| public.user_invitations | fk_user_invitations_inviter_id | FOREIGN KEY | inviter_id | public.profiles.id |
| public.user_invitations | user_invitations_pkey | PRIMARY KEY | id | public.user_invitations.id |
| public.user_invitations | user_invitations_status_check | CHECK |  | public.user_invitations.status |
| public.user_invitations | user_invitations_token_key | UNIQUE | token | public.user_invitations.token |
| public.user_rate_limits | 2200_22692_1_not_null | CHECK |  |  |
| public.user_rate_limits | 2200_22692_2_not_null | CHECK |  |  |
| public.user_rate_limits | 2200_22692_4_not_null | CHECK |  |  |
| public.user_rate_limits | 2200_22692_5_not_null | CHECK |  |  |
| public.user_rate_limits | fk_user_rate_limits_user_id | FOREIGN KEY | user_id | public.profiles.id |
| public.user_rate_limits | user_rate_limits_pkey | PRIMARY KEY | action_type | public.user_rate_limits.action_type |
| public.user_rate_limits | user_rate_limits_pkey | PRIMARY KEY | user_id | public.user_rate_limits.action_type |
| public.user_rate_limits | user_rate_limits_pkey | PRIMARY KEY | user_id | public.user_rate_limits.user_id |
| public.user_rate_limits | user_rate_limits_pkey | PRIMARY KEY | action_type | public.user_rate_limits.user_id |
| public.user_resumes | 2200_22700_1_not_null | CHECK |  |  |
| public.user_resumes | 2200_22700_2_not_null | CHECK |  |  |
| public.user_resumes | 2200_22700_3_not_null | CHECK |  |  |
| public.user_resumes | 2200_22700_4_not_null | CHECK |  |  |
| public.user_resumes | 2200_22700_8_not_null | CHECK |  |  |
| public.user_resumes | user_resumes_pkey | PRIMARY KEY | id | public.user_resumes.id |
| public.user_resumes | user_resumes_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.user_roles | 2200_22708_1_not_null | CHECK |  |  |
| public.user_roles | 2200_22708_2_not_null | CHECK |  |  |
| public.user_roles | 2200_22708_3_not_null | CHECK |  |  |
| public.user_roles | fk_user_roles_profile_id | FOREIGN KEY | profile_id | public.profiles.id |
| public.user_roles | user_roles_pkey | PRIMARY KEY | id | public.user_roles.id |
| public.user_roles | user_roles_profile_id_role_id_key | UNIQUE | profile_id | public.user_roles.role_id |
| public.user_roles | user_roles_profile_id_role_id_key | UNIQUE | profile_id | public.user_roles.profile_id |
| public.user_roles | user_roles_profile_id_role_id_key | UNIQUE | role_id | public.user_roles.profile_id |
| public.user_roles | user_roles_profile_id_role_id_key | UNIQUE | role_id | public.user_roles.role_id |
| public.user_roles | user_roles_role_id_fkey | FOREIGN KEY | role_id | public.roles.id |
| public.user_warnings | 2200_22714_1_not_null | CHECK |  |  |
| public.user_warnings | 2200_22714_2_not_null | CHECK |  |  |
| public.user_warnings | 2200_22714_3_not_null | CHECK |  |  |
| public.user_warnings | 2200_22714_5_not_null | CHECK |  |  |
| public.user_warnings | 2200_22714_6_not_null | CHECK |  |  |
| public.user_warnings | 2200_22714_7_not_null | CHECK |  |  |
| public.user_warnings | user_warnings_pkey | PRIMARY KEY | id | public.user_warnings.id |
| public.user_warnings | user_warnings_report_id_fkey | FOREIGN KEY | report_id | public.reports.id |
| public.user_warnings | user_warnings_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |
| public.user_warnings | user_warnings_warned_by_fkey | FOREIGN KEY | warned_by | public.profiles.id |
| public.whatsapp_mock_outbox | 2200_22869_1_not_null | CHECK |  |  |
| public.whatsapp_mock_outbox | 2200_22869_6_not_null | CHECK |  |  |
| public.whatsapp_mock_outbox | 2200_22869_7_not_null | CHECK |  |  |
| public.whatsapp_mock_outbox | whatsapp_mock_outbox_pkey | PRIMARY KEY | id | public.whatsapp_mock_outbox.id |
| public.whatsapp_mock_outbox | whatsapp_mock_outbox_user_id_fkey | FOREIGN KEY | user_id | public.profiles.id |

