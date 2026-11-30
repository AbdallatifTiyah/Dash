# Dash — بصيرة الأعمال AI

موقع تشخيص الوضع التسويقي والإداري والمالي للمشاريع (30 سؤالاً + تقرير + PDF).

| الملف | الوظيفة |
|---|---|
| `index.html` | الموقع العام: الاختبار، التقرير، الطباعة/PDF، وحفظ كل تقييم مكتمل في Supabase |
| `admin.html` | لوحة الإدارة (`/admin`): تسجيل دخول، مؤشرات، جدول التقييمات، التفاصيل، الحذف، تصدير CSV |
| `vercel.json` | روابط نظيفة (`/admin`) ومنع فهرسة لوحة الإدارة |

## قاعدة البيانات (Supabase — مشروع cascade)
- `baseera_submissions`: التقييمات. الزوار يستطيعون **الإضافة فقط** (RLS)، والقراءة/الحذف للمسؤولين فقط.
- `baseera_admins`: معرّفات حسابات المسؤولين (Supabase Auth).

إضافة مسؤول جديد (بعد أن ينشئ حسابه من صفحة `/admin`):

```sql
insert into public.baseera_admins (user_id)
select id from auth.users where email = 'EMAIL_HERE';
```

النشر تلقائي على Vercel عند كل تعديل على فرع `main`.
