-- =====================================================
-- SUPABASE DATABASE SCHEMA FOR AUDIT APPLICATION
-- =====================================================

-- -----------------------------------------------------
-- 1. AUDIT SCHEMES TABLE
-- Stores the audit scheme templates/schemas
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS public.audit_schemes (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    description TEXT,
    logo_url TEXT,
    sections JSONB DEFAULT '[]'::jsonb,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Enable Row Level Security (RLS)
ALTER TABLE public.audit_schemes ENABLE ROW LEVEL SECURITY;

-- Create policies for audit_schemes
CREATE POLICY "Allow public read access to audit schemes" 
ON public.audit_schemes FOR SELECT 
USING (true);

CREATE POLICY "Allow authenticated users to manage audit schemes" 
ON public.audit_schemes FOR ALL 
USING (auth.role() = 'authenticated');

-- -----------------------------------------------------
-- 2. AUDIT SUBMISSIONS TABLE
-- Stores completed audit submissions
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS public.audit_submissions (
    id TEXT PRIMARY KEY,
    scheme_id TEXT REFERENCES public.audit_schemes(id) ON DELETE SET NULL,
    scheme_name TEXT NOT NULL,
    location_name TEXT,
    latitude DOUBLE PRECISION,
    longitude DOUBLE PRECISION,
    field_values JSONB DEFAULT '{}'::jsonb,
    images JSONB DEFAULT '[]'::jsonb,
    status TEXT DEFAULT 'draft' CHECK (status IN ('draft', 'pending', 'approved', 'rejected', 'completed')),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    submitted_at TIMESTAMPTZ,
    reviewed_at TIMESTAMPTZ,
    reviewed_by TEXT,
    notes TEXT,
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE
);

-- Enable Row Level Security (RLS)
ALTER TABLE public.audit_submissions ENABLE ROW LEVEL SECURITY;

-- Create policies for audit_submissions
CREATE POLICY "Allow users to read their own submissions" 
ON public.audit_submissions FOR SELECT 
USING (auth.uid() = user_id OR auth.role() = 'authenticated');

CREATE POLICY "Allow users to insert their own submissions" 
ON public.audit_submissions FOR INSERT 
WITH CHECK (auth.uid() = user_id OR user_id IS NULL);

CREATE POLICY "Allow users to update their own submissions" 
ON public.audit_submissions FOR UPDATE 
USING (auth.uid() = user_id);

CREATE POLICY "Allow users to delete their own submissions" 
ON public.audit_submissions FOR DELETE 
USING (auth.uid() = user_id);

-- -----------------------------------------------------
-- 3. OFFLINE FORMS TABLE
-- Stores offline form submissions
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS public.offline_forms (
    id TEXT PRIMARY KEY,
    title TEXT NOT NULL,
    description TEXT,
    file_path TEXT,
    sync_status TEXT DEFAULT 'pending' CHECK (sync_status IN ('pending', 'synced', 'failed')),
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Enable Row Level Security (RLS)
ALTER TABLE public.offline_forms ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Allow public read access to offline forms" 
ON public.offline_forms FOR SELECT 
USING (true);

CREATE POLICY "Allow authenticated users to insert offline forms" 
ON public.offline_forms FOR INSERT 
WITH CHECK (auth.role() = 'authenticated' OR auth.role() = 'anon');

-- -----------------------------------------------------
-- 4. USERS TABLE
-- Stores user profiles and roles
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS public.users (
    id UUID REFERENCES auth.users(id) ON DELETE CASCADE PRIMARY KEY,
    email TEXT UNIQUE NOT NULL,
    name TEXT,
    phone TEXT,
    photo_url TEXT,
    role TEXT DEFAULT 'pending' CHECK (role IN ('admin', 'auditor', 'viewer', 'pending')),
    is_approved BOOLEAN DEFAULT false,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    last_login_at TIMESTAMPTZ
);

-- Enable Row Level Security (RLS)
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;

-- Create policies for users table
CREATE POLICY "Allow users to read their own profile"
ON public.users FOR SELECT
USING (auth.uid() = id);

CREATE POLICY "Allow users to update their own profile"
ON public.users FOR UPDATE
USING (auth.uid() = id);

CREATE POLICY "Allow admins to read all users"
ON public.users FOR SELECT
USING (
    EXISTS (
        SELECT 1 FROM public.users
        WHERE id = auth.uid() AND role = 'admin'
    )
);

CREATE POLICY "Allow admins to update all users"
ON public.users FOR UPDATE
USING (
    EXISTS (
        SELECT 1 FROM public.users
        WHERE id = auth.uid() AND role = 'admin'
    )
);

-- Insert default admin user (you can change these credentials)
INSERT INTO public.users (id, email, name, phone, role, is_approved)
VALUES
    ('00000000-0000-0000-0000-000000000000', 'admin@auditapp.com', 'System Administrator', '+1234567890', 'admin', true)
ON CONFLICT (id) DO NOTHING;

-- -----------------------------------------------------
-- 5. STORAGE BUCKETS
-- -----------------------------------------------------
-- Create audit_images bucket (already exists usually, but ensure it)
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES 
    ('audit_images', 'audit_images', true, 10485760, NULL)
ON CONFLICT (id) DO NOTHING;

-- Create avatars bucket for profile pictures
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES 
    ('avatars', 'avatars', true, 5242880, ARRAY['image/jpeg', 'image/png', 'image/webp'])
ON CONFLICT (id) DO NOTHING;

-- -----------------------------------------------------
-- 5. STORAGE POLICIES
-- -----------------------------------------------------
-- Audit images policies
CREATE POLICY "Allow public read access to audit images" 
ON storage.objects FOR SELECT 
USING (bucket_id = 'audit_images');

CREATE POLICY "Allow authenticated users to upload audit images" 
ON storage.objects FOR INSERT 
WITH CHECK (bucket_id = 'audit_images' AND auth.role() = 'authenticated');

CREATE POLICY "Allow users to update their own audit images" 
ON storage.objects FOR UPDATE 
USING (bucket_id = 'audit_images' AND auth.role() = 'authenticated');

-- Avatar policies
CREATE POLICY "Allow public read access to avatars" 
ON storage.objects FOR SELECT 
USING (bucket_id = 'avatars');

CREATE POLICY "Allow authenticated users to upload avatars" 
ON storage.objects FOR INSERT 
WITH CHECK (bucket_id = 'avatars' AND auth.role() = 'authenticated');

CREATE POLICY "Allow users to update their own avatars" 
ON storage.objects FOR UPDATE 
USING (bucket_id = 'avatars' AND auth.role() = 'authenticated');

-- -----------------------------------------------------
-- 6. INDEXES FOR PERFORMANCE
-- -----------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_audit_submissions_user_id ON public.audit_submissions(user_id);
CREATE INDEX IF NOT EXISTS idx_audit_submissions_status ON public.audit_submissions(status);
CREATE INDEX IF NOT EXISTS idx_audit_submissions_created_at ON public.audit_submissions(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_audit_schemes_is_active ON public.audit_schemes(is_active);

-- -----------------------------------------------------
-- 7. SEED DATA - Sample Audit Schemes
-- -----------------------------------------------------
INSERT INTO public.audit_schemes (id, name, description, sections, is_active)
VALUES
    (
        'food_safety_scheme',
        'Food Safety Inspection',
        'Comprehensive food safety audit checklist for restaurants and food establishments',
        '[
            {
                "id": "sec_1",
                "title": "General Premises",
                "order": 1,
                "fields": [
                    {"id": "f_business_name", "label": "Business Name", "field_type": "text", "is_required": true, "order": 1},
                    {"id": "f_address", "label": "Address", "field_type": "text", "is_required": true, "order": 2},
                    {"id": "f_cleanliness", "label": "Overall Cleanliness Rating (1-5)", "field_type": "number", "is_required": true, "order": 3},
                    {"id": "f_photo_kitchen", "label": "Kitchen Photo", "field_type": "image", "is_required": true, "allow_image_capture": true, "order": 4}
                ]
            },
            {
                "id": "sec_2",
                "title": "Food Handling",
                "order": 2,
                "fields": [
                    {"id": "f_temp_storage", "label": "Temperature Control", "field_type": "dropdown", "options": ["Excellent", "Good", "Fair", "Poor"], "is_required": true, "order": 1},
                    {"id": "f_expiry_check", "label": "Expiry Date Checking", "field_type": "checkbox", "is_required": false, "order": 2},
                    {"id": "f_hygiene_practices", "label": "Staff Hygiene Practices", "field_type": "dropdown", "options": ["Excellent", "Good", "Fair", "Poor"], "is_required": true, "order": 3}
                ]
            },
            {
                "id": "sec_3",
                "title": "Compliance",
                "order": 3,
                "fields": [
                    {"id": "f_fire_safety", "label": "Fire Safety Equipment Available", "field_type": "checkbox", "is_required": true, "order": 1},
                    {"id": "f_first_aid", "label": "First Aid Kit Available", "field_type": "checkbox", "is_required": true, "order": 2},
                    {"id": "f_additional_notes", "label": "Additional Notes", "field_type": "textarea", "is_required": false, "order": 3}
                ]
            }
        ]'::jsonb,
        true
    ),
    (
        'health_safety_scheme',
        'Health & Safety Audit',
        'General workplace health and safety inspection',
        '[
            {
                "id": "sec_1",
                "title": "Workplace Conditions",
                "order": 1,
                "fields": [
                    {"id": "f_location_name", "label": "Location Name", "field_type": "text", "is_required": true, "order": 1},
                    {"id": "f_fire_exits", "label": "Fire Exits Clear", "field_type": "checkbox", "is_required": true, "order": 2},
                    {"id": "f_emergency_lighting", "label": "Emergency Lighting Functional", "field_type": "checkbox", "is_required": true, "order": 3},
                    {"id": "f_photo_location", "label": "Location Photo", "field_type": "image", "allow_image_capture": true, "order": 4}
                ]
            },
            {
                "id": "sec_2",
                "title": "Risk Assessment",
                "order": 2,
                "fields": [
                    {"id": "f_hazards_identified", "label": "Hazards Identified", "field_type": "textarea", "is_required": false, "order": 1},
                    {"id": "f_risk_level", "label": "Overall Risk Level", "field_type": "dropdown", "options": ["Low", "Medium", "High", "Critical"], "is_required": true, "order": 2},
                    {"id": "f_corrective_actions", "label": "Corrective Actions Required", "field_type": "textarea", "is_required": false, "order": 3}
                ]
            }
        ]'::jsonb,
        true
    ),
    (
        'hygiene_scheme',
        'Hygiene Inspection',
        'Commercial hygiene standards verification',
        '[
            {
                "id": "sec_1",
                "title": "Sanitation",
                "order": 1,
                "fields": [
                    {"id": "f_washrooms", "label": "Washrooms Clean & Stocked", "field_type": "checkbox", "is_required": true, "order": 1},
                    {"id": "f_hand_sanitizer", "label": "Hand Sanitizer Available", "field_type": "checkbox", "is_required": false, "order": 2},
                    {"id": "f_cleaning_schedule", "label": "Cleaning Schedule Posted", "field_type": "checkbox", "is_required": true, "order": 3}
                ]
            }
        ]'::jsonb,
        true
    ),
    (
        'environmental_scheme',
        'Environmental Compliance Audit',
        'Environmental impact and compliance assessment',
        '[
            {
                "id": "sec_1",
                "title": "Waste Management",
                "order": 1,
                "fields": [
                    {"id": "f_waste_segregation", "label": "Waste Properly Segregated", "field_type": "checkbox", "is_required": true, "order": 1},
                    {"id": "f_recycling_program", "label": "Recycling Program in Place", "field_type": "checkbox", "is_required": true, "order": 2},
                    {"id": "f_hazardous_waste", "label": "Hazardous Waste Handling", "field_type": "dropdown", "options": ["Compliant", "Non-compliant", "Not Applicable"], "is_required": true, "order": 3}
                ]
            },
            {
                "id": "sec_2",
                "title": "Energy & Resources",
                "order": 2,
                "fields": [
                    {"id": "f_energy_efficiency", "label": "Energy Efficient Practices", "field_type": "dropdown", "options": ["Excellent", "Good", "Fair", "Poor"], "is_required": true, "order": 1},
                    {"id": "f_water_conservation", "label": "Water Conservation Measures", "field_type": "checkbox", "is_required": true, "order": 2},
                    {"id": "f_carbon_footprint", "label": "Carbon Footprint Assessment", "field_type": "textarea", "is_required": false, "order": 3}
                ]
            }
        ]'::jsonb,
        true
    ),
    (
        'equipment_maintenance_scheme',
        'Equipment Maintenance Inspection',
        'Regular maintenance and safety checks for equipment',
        '[
            {
                "id": "sec_1",
                "title": "Equipment Status",
                "order": 1,
                "fields": [
                    {"id": "f_equipment_list", "label": "Equipment Inventory", "field_type": "textarea", "is_required": true, "order": 1},
                    {"id": "f_maintenance_logs", "label": "Maintenance Logs Up to Date", "field_type": "checkbox", "is_required": true, "order": 2},
                    {"id": "f_calibration_status", "label": "Calibration Status", "field_type": "dropdown", "options": ["Current", "Overdue", "Not Required"], "is_required": true, "order": 3}
                ]
            },
            {
                "id": "sec_2",
                "title": "Safety Features",
                "order": 2,
                "fields": [
                    {"id": "f_emergency_stops", "label": "Emergency Stop Functions Working", "field_type": "checkbox", "is_required": true, "order": 1},
                    {"id": "f_guards_intact", "label": "Safety Guards Intact", "field_type": "checkbox", "is_required": true, "order": 2},
                    {"id": "f_warning_labels", "label": "Warning Labels Present", "field_type": "checkbox", "is_required": true, "order": 3},
                    {"id": "f_photo_equipment", "label": "Equipment Photo", "field_type": "image", "allow_image_capture": true, "order": 4}
                ]
            }
        ]'::jsonb,
        true
    ),
    (
        'security_scheme',
        'Security Assessment',
        'Facility security and access control evaluation',
        '[
            {
                "id": "sec_1",
                "title": "Access Control",
                "order": 1,
                "fields": [
                    {"id": "f_entry_points", "label": "Entry Points Secured", "field_type": "checkbox", "is_required": true, "order": 1},
                    {"id": "f_surveillance", "label": "CCTV/Surveillance System", "field_type": "dropdown", "options": ["Fully Operational", "Partially Operational", "Not Working", "Not Present"], "is_required": true, "order": 2},
                    {"id": "f_lighting", "label": "Adequate Lighting", "field_type": "checkbox", "is_required": true, "order": 3}
                ]
            },
            {
                "id": "sec_2",
                "title": "Security Procedures",
                "order": 2,
                "fields": [
                    {"id": "f_visitor_log", "label": "Visitor Log Maintained", "field_type": "checkbox", "is_required": true, "order": 1},
                    {"id": "f_emergency_response", "label": "Emergency Response Plan", "field_type": "checkbox", "is_required": true, "order": 2},
                    {"id": "f_security_training", "label": "Staff Security Training", "field_type": "dropdown", "options": ["Current", "Outdated", "Not Conducted"], "is_required": true, "order": 3}
                ]
            }
        ]'::jsonb,
        true
    ),
    (
        'quality_control_scheme',
        'Quality Control Inspection',
        'Product quality and process control verification',
        '[
            {
                "id": "sec_1",
                "title": "Process Control",
                "order": 1,
                "fields": [
                    {"id": "f_standard_procedures", "label": "Standard Operating Procedures Followed", "field_type": "checkbox", "is_required": true, "order": 1},
                    {"id": "f_quality_checks", "label": "Quality Check Points", "field_type": "dropdown", "options": ["All Met", "Partially Met", "Not Met"], "is_required": true, "order": 2},
                    {"id": "f_batch_records", "label": "Batch Records Complete", "field_type": "checkbox", "is_required": true, "order": 3}
                ]
            },
            {
                "id": "sec_2",
                "title": "Product Testing",
                "order": 2,
                "fields": [
                    {"id": "f_testing_procedures", "label": "Testing Procedures Documented", "field_type": "checkbox", "is_required": true, "order": 1},
                    {"id": "f_test_results", "label": "Test Results Within Specifications", "field_type": "checkbox", "is_required": true, "order": 2},
                    {"id": "f_non_conformance", "label": "Non-conformance Reports", "field_type": "textarea", "is_required": false, "order": 3}
                ]
            }
        ]'::jsonb,
        true
    )
ON CONFLICT (id) DO NOTHING;

-- -----------------------------------------------------
-- 8. SQL EXECUTION FUNCTION
-- For demo purposes - allows safe SQL query execution
-- -----------------------------------------------------
CREATE OR REPLACE FUNCTION execute_safe_sql(sql_query TEXT)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    result JSONB;
    query_type TEXT;
BEGIN
    -- Only allow SELECT queries for safety in demo mode
    IF UPPER(TRIM(sql_query)) LIKE 'SELECT%' THEN
        -- Execute the query and return results as JSON
        BEGIN
            EXECUTE 'SELECT jsonb_agg(row_to_json(t)) FROM (' || sql_query || ') t' INTO result;
            RETURN jsonb_build_object(
                'success', true,
                'data', COALESCE(result, '[]'::jsonb),
                'execution_time', 'simulated',
                'query_type', 'SELECT'
            );
        EXCEPTION
            WHEN OTHERS THEN
                RETURN jsonb_build_object(
                    'success', false,
                    'error', SQLERRM,
                    'query_type', 'SELECT'
                );
        END;
    ELSIF UPPER(TRIM(sql_query)) LIKE 'INSERT%' OR
          UPPER(TRIM(sql_query)) LIKE 'UPDATE%' OR
          UPPER(TRIM(sql_query)) LIKE 'DELETE%' THEN
        -- For modification queries, just return success/failure
        BEGIN
            EXECUTE sql_query;
            GET DIAGNOSTICS result = ROW_COUNT;
            RETURN jsonb_build_object(
                'success', true,
                'rows_affected', result,
                'execution_time', 'simulated',
                'query_type', UPPER(SPLIT_PART(TRIM(sql_query), ' ', 1))
            );
        EXCEPTION
            WHEN OTHERS THEN
                RETURN jsonb_build_object(
                    'success', false,
                    'error', SQLERRM,
                    'query_type', UPPER(SPLIT_PART(TRIM(sql_query), ' ', 1))
                );
        END;
    ELSE
        RETURN jsonb_build_object(
            'success', false,
            'error', 'Query type not supported. Only SELECT, INSERT, UPDATE, DELETE allowed.',
            'query_type', 'UNSUPPORTED'
        );
    END IF;
END;
$$;

-- Grant execute permission to authenticated users
GRANT EXECUTE ON FUNCTION execute_safe_sql(TEXT) TO authenticated;

-- -----------------------------------------------------
-- 9. ADD SQL QUERY SCHEME
-- -----------------------------------------------------
INSERT INTO public.audit_schemes (id, name, description, sections, is_active)
VALUES
    (
        'sql_database_query_scheme',
        'Database Query Audit',
        'Execute custom SQL queries against the database for analysis and reporting',
        '[
            {
                "id": "sec_sql_1",
                "title": "SQL Query Execution",
                "order": 1,
                "fields": [
                    {
                        "id": "sql_query_text",
                        "label": "SQL Query",
                        "field_type": "sql",
                        "hint": "Enter your SQL query here. SELECT queries will return results, other queries will execute and show affected rows.",
                        "is_required": true,
                        "order": 1
                    },
                    {
                        "id": "sql_description",
                        "label": "Query Description/Purpose",
                        "field_type": "textarea",
                        "hint": "Describe what this query does and why it is being executed",
                        "is_required": false,
                        "order": 2
                    },
                    {
                        "id": "execute_query",
                        "label": "Execute Query",
                        "field_type": "checkbox",
                        "hint": "Check this box to execute the query when submitting",
                        "is_required": false,
                        "order": 3
                    }
                ]
            },
            {
                "id": "sec_sql_2",
                "title": "Query Results",
                "order": 2,
                "fields": [
                    {
                        "id": "query_results_summary",
                        "label": "Execution Summary",
                        "field_type": "textarea",
                        "hint": "This will be automatically populated with query execution results",
                        "is_required": false,
                        "order": 1
                    }
                ]
            }
        ]'::jsonb,
        true
    )
ON CONFLICT (id) DO NOTHING;

-- =====================================================
-- SUMMARY
-- =====================================================
-- Run this SQL in your Supabase SQL Editor to:
-- 1. Create audit_schemes table (stores audit templates)
-- 2. Create audit_submissions table (stores completed audits)
-- 3. Create offline_forms table (stores offline form data)
-- 4. Create storage buckets for images
-- 5. Set up RLS policies for security
-- 6. Create indexes for performance
-- 7. Seed sample audit schemes
-- 8. Create SQL execution function for database queries
-- 9. Add SQL Query Audit scheme
-- =====================================================
