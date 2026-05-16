# Environment Variables for Paycrypt Admin Panel

## Required Environment Variables

### Supabase Configuration
```
NEXT_PUBLIC_SUPABASE_URL=your-supabase-project-url
NEXT_PUBLIC_SUPABASE_ANON_KEY=your-supabase-anon-key
```

### API Configuration
```
NEXT_PUBLIC_API_URL=https://your-backend-api-url.com
```

### Admin Authentication
```
ADMIN_SESSION_COOKIE=paycrypt_admin_session
ADMIN_TOKEN=your-secure-admin-token
```

## Vercel Deployment Setup

1. Install Vercel CLI:
```bash
npm i -g vercel
```

2. Login to Vercel:
```bash
vercel login
```

3. Deploy to Vercel:
```bash
cd apps/admin
vercel --prod
```

4. Set environment variables in Vercel dashboard:
- Go to Vercel project settings
- Add all required environment variables
- Redeploy if needed

## Environment Variable Values

Replace the placeholder values with your actual configuration:

- `your-supabase-project-url`: Your Supabase project URL
- `your-supabase-anon-key`: Your Supabase anonymous key
- `https://your-backend-api-url.com`: Your deployed backend API URL
- `your-secure-admin-token`: A secure token for admin authentication
