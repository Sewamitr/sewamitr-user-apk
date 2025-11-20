# Supabase Setup Guide

Complete guide to set up Supabase backend for SewaMitr app.

## Step 1: Create Supabase Project

1. Go to [supabase.com](https://supabase.com)
2. Sign up / Log in
3. Click "New Project"
4. Fill in:
   - **Name**: SewaMitr
   - **Database Password**: (save this securely)
   - **Region**: Choose closest to your users
5. Wait 2-3 minutes for project creation

## Step 2: Database Setup

Go to **SQL Editor** in Supabase dashboard and run these commands:

### Create Users Table

```sql
CREATE TABLE users (
  id UUID REFERENCES auth.users ON DELETE CASCADE PRIMARY KEY,
  email TEXT UNIQUE NOT NULL,
  name TEXT NOT NULL,
  photo_url TEXT,
  language TEXT DEFAULT 'en',
  total_reports INTEGER DEFAULT 0,
  resolved_issues INTEGER DEFAULT 0,
  community_rank INTEGER DEFAULT 0,
  points INTEGER DEFAULT 0,
  location TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE users ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own profile" ON users
  FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update own profile" ON users
  FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Users can insert own profile" ON users
  FOR INSERT WITH CHECK (auth.uid() = id);
```

### Create Issues Table

```sql
CREATE TABLE issues (
  id SERIAL PRIMARY KEY,
  user_id UUID REFERENCES users(id) ON DELETE CASCADE NOT NULL,
  category TEXT NOT NULL,
  description TEXT NOT NULL,
  latitude DOUBLE PRECISION NOT NULL,
  longitude DOUBLE PRECISION NOT NULL,
  address TEXT NOT NULL,
  media_urls TEXT[] DEFAULT '{}',
  audio_url TEXT,
  status TEXT DEFAULT 'pending',
  upvotes INTEGER DEFAULT 0,
  progress INTEGER DEFAULT 0,
  assigned_to TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE issues ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Anyone can view issues" ON issues
  FOR SELECT USING (true);

CREATE POLICY "Users can create issues" ON issues
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own issues" ON issues
  FOR UPDATE USING (auth.uid() = user_id);
```

### Create Votes Table

```sql
CREATE TABLE votes (
  id SERIAL PRIMARY KEY,
  issue_id INTEGER REFERENCES issues(id) ON DELETE CASCADE NOT NULL,
  user_id UUID REFERENCES users(id) ON DELETE CASCADE NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(issue_id, user_id)
);

ALTER TABLE votes ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Anyone can view votes" ON votes
  FOR SELECT USING (true);

CREATE POLICY "Users can create votes" ON votes
  FOR INSERT WITH CHECK (auth.uid() = user_id);
```

### Create Notifications Table

```sql
CREATE TABLE notifications (
  id SERIAL PRIMARY KEY,
  user_id UUID REFERENCES users(id) ON DELETE CASCADE NOT NULL,
  issue_id INTEGER REFERENCES issues(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  message TEXT NOT NULL,
  type TEXT DEFAULT 'info',
  is_read BOOLEAN DEFAULT false,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own notifications" ON notifications
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "System can create notifications" ON notifications
  FOR INSERT WITH CHECK (true);

CREATE POLICY "Users can update own notifications" ON notifications
  FOR UPDATE USING (auth.uid() = user_id);
```

### Create Helper Functions

```sql
-- Function to upvote an issue
CREATE OR REPLACE FUNCTION upvote_issue(issue_id INTEGER)
RETURNS VOID AS $$
BEGIN
  UPDATE issues 
  SET upvotes = upvotes + 1 
  WHERE id = issue_id;
END;
$$ LANGUAGE plpgsql;

-- Function to get nearby issues
CREATE OR REPLACE FUNCTION get_nearby_issues(
  lat DOUBLE PRECISION, 
  lng DOUBLE PRECISION, 
  radius_km DOUBLE PRECISION
)
RETURNS TABLE (
  id INTEGER,
  user_id UUID,
  category TEXT,
  description TEXT,
  latitude DOUBLE PRECISION,
  longitude DOUBLE PRECISION,
  address TEXT,
  media_urls TEXT[],
  audio_url TEXT,
  status TEXT,
  upvotes INTEGER,
  progress INTEGER,
  assigned_to TEXT,
  created_at TIMESTAMP WITH TIME ZONE,
  updated_at TIMESTAMP WITH TIME ZONE,
  distance_km DOUBLE PRECISION
) AS $$
BEGIN
  RETURN QUERY
  SELECT 
    i.*,
    (6371 * acos(
      cos(radians(lat)) * cos(radians(i.latitude)) * 
      cos(radians(i.longitude) - radians(lng)) + 
      sin(radians(lat)) * sin(radians(i.latitude))
    )) AS distance_km
  FROM issues i
  WHERE (6371 * acos(
    cos(radians(lat)) * cos(radians(i.latitude)) * 
    cos(radians(i.longitude) - radians(lng)) + 
    sin(radians(lat)) * sin(radians(i.latitude))
  )) <= radius_km
  ORDER BY distance_km;
END;
$$ LANGUAGE plpgsql;
```

## Step 3: Storage Setup

### Create Storage Bucket

1. Go to **Storage** in Supabase dashboard
2. Click "Create Bucket"
3. Name: `sewamitr`
4. Set to **Public**
5. Click "Create"

### Set Storage Policies

Go to **Storage** > **Policies** and add:

```sql
-- Allow anyone to view files
CREATE POLICY "Anyone can view files" ON storage.objects
  FOR SELECT USING (bucket_id = 'sewamitr');

-- Allow authenticated users to upload
CREATE POLICY "Authenticated users can upload" ON storage.objects
  FOR INSERT WITH CHECK (
    bucket_id = 'sewamitr' AND 
    auth.role() = 'authenticated'
  );

-- Allow users to update own files
CREATE POLICY "Users can update own files" ON storage.objects
  FOR UPDATE USING (
    bucket_id = 'sewamitr' AND 
    auth.uid()::text = (storage.foldername(name))[1]
  );

-- Allow users to delete own files
CREATE POLICY "Users can delete own files" ON storage.objects
  FOR DELETE USING (
    bucket_id = 'sewamitr' AND 
    auth.uid()::text = (storage.foldername(name))[1]
  );
```

## Step 4: Enable Realtime

1. Go to **Database** > **Replication**
2. Enable replication for `issues` table
3. This allows real-time notifications when issues are updated

## Step 5: Authentication Setup

1. Go to **Authentication** > **Providers**
2. Enable **Email** provider
3. Disable email confirmation (for testing):
   - Go to **Authentication** > **Settings**
   - Uncheck "Enable email confirmations"
4. Configure email templates (optional)

## Step 5: Get API Credentials

1. Go to **Settings** > **API**
2. Copy:
   - **Project URL** (e.g., `https://xxx.supabase.co`)
   - **anon public** key

## Step 6: Configure Flutter App

Create `.env` file:

```bash
cp .env.example .env
```

Edit `.env` and add your credentials:

```
SUPABASE_URL=https://your-project-id.supabase.co
SUPABASE_ANON_KEY=your-anon-key-here
```

## Storage Structure

Your Supabase storage will organize files like this:

```
sewamitr/
├── issues/
│   └── {user_id}/
│       ├── 1234567890_image.jpg
│       ├── 1234567891_image.jpg
│       └── ...
└── audio/
    └── {user_id}/
        ├── audio_1234567890.m4a
        ├── audio_1234567891.m4a
        └── ...
```

## Testing Setup

### Test 1: Database Connection

1. Run the app: `flutter run`
2. Create an account with email/password
3. Check **Authentication** > **Users** in Supabase
4. User should appear in the list

### Test 2: User Profile Creation

1. After signup, check **Table Editor** > **users**
2. Your user profile should be created automatically
3. Verify all fields are populated

### Test 3: Storage Upload

1. In the app, tap "Report Issue"
2. Add a photo and fill in details
3. Submit the issue
4. Check **Storage** > **sewamitr** bucket
5. Files should appear in `issues/{user_id}/`

### Test 4: Issues Table

1. After reporting an issue
2. Go to **Table Editor** > **issues**
3. Issue should appear with:
   - Description
   - Location (lat/lng)
   - Media URLs
   - Status: pending
   - Upvotes: 0

### Test 5: Upvoting

1. In the app, go to Community Feed
2. Tap the thumbs up icon on any issue
3. Check **Table Editor** > **issues**
4. Upvote count should increase

## Security Notes

- ✅ Row Level Security (RLS) is enabled on all tables
- ✅ Users can only modify their own data
- ✅ All issues are publicly viewable (for community)
- ✅ Storage is organized by user ID
- ✅ Anon key is safe to expose in mobile apps
- ✅ Never expose service_role key

## Common Issues & Solutions

### Issue: "New row violates row-level security policy"

**Solution:**
- Make sure all RLS policies are created
- Check user is authenticated before creating data
- Verify `user_id` matches `auth.uid()`

### Issue: "relation does not exist"

**Solution:**
- Run all SQL commands in the correct order
- Check table names are spelled correctly
- Refresh Supabase dashboard

### Issue: Storage upload fails

**Solution:**
- Verify bucket name is exactly "sewamitr"
- Check bucket is set to Public
- Ensure storage policies are created
- Verify user is authenticated

### Issue: Can't see uploaded files

**Solution:**
- Check file path format: `issues/{user_id}/filename.jpg`
- Verify storage policies allow SELECT
- Check bucket is public

### Issue: Email confirmation required

**Solution:**
- Go to **Authentication** > **Settings**
- Uncheck "Enable email confirmations"
- Or set up email templates for production

## Production Checklist

Before deploying to production:

- [ ] All database tables created
- [ ] RLS policies enabled and tested
- [ ] Storage bucket created and public
- [ ] Storage policies configured
- [ ] Email auth enabled
- [ ] Email confirmations configured (optional)
- [ ] API keys added to `.env`
- [ ] Test user signup flow
- [ ] Test issue creation with photos
- [ ] Test audio recording and upload
- [ ] Test upvoting functionality
- [ ] Test nearby issues query
- [ ] Verify RLS prevents unauthorized access
- [ ] Set up email templates (production)
- [ ] Configure custom domain (optional)

## Database Schema Overview

### users table
- Stores user profiles
- Linked to auth.users
- Tracks reports, points, rank

### issues table
- Stores reported civic issues
- Contains location data
- Tracks status and upvotes
- Links to media files

### Storage buckets
- `sewamitr`: Public bucket for all media
- Organized by user ID
- Supports images and audio

## Performance Tips

1. **Indexes**: Supabase auto-creates indexes on foreign keys
2. **Nearby Issues**: Uses efficient geospatial calculation
3. **Storage**: Files are served via CDN
4. **RLS**: Policies are optimized for performance

## Backup & Recovery

Supabase automatically backs up your database:
- Point-in-time recovery available
- Daily backups on paid plans
- Export data via SQL Editor

## Monitoring

Monitor your app in Supabase dashboard:
- **Database**: Query performance
- **Storage**: Usage and bandwidth
- **Auth**: User signups and logins
- **API**: Request logs

## Cost Estimation

Free tier includes:
- 500MB database
- 1GB storage
- 50,000 monthly active users
- Unlimited API requests

Perfect for development and small deployments!

## Need Help?

- [Supabase Documentation](https://supabase.com/docs)
- [Supabase Discord](https://discord.supabase.com)
- [Flutter Supabase Package](https://pub.dev/packages/supabase_flutter)
- Check app logs for detailed error messages

## Estimated Setup Time

- Account creation: 2 minutes
- Database setup: 5 minutes
- Storage setup: 3 minutes
- Testing: 5 minutes
- **Total: ~15 minutes**

---

**You're all set! 🎉** Your Supabase backend is ready for the SewaMitr app.
