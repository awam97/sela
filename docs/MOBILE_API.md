# Sela mobile API

Base URL: `https://<host>/api` (the app uses `https://sela-plus.ly/api`).

All responses are JSON with `"status": "success"` or `"status": "error"` plus a `message` (Arabic). Errors use proper HTTP codes: `400` bad input, `401` not signed in / token expired (`"code": "unauthenticated"`), `403` wrong role (`"code": "forbidden"`), `404` not found or not in your school, `409` already processed, `429` too many attempts, `503` maintenance mode.

Bodies can be JSON (`Content-Type: application/json`) or form fields. Read endpoints for school staff accept `?year=2025-2026` to view another academic year (see `GET /years`), and super admins pass `?school_id=` where a school is needed.

## Authentication

1. `POST /login` `{username, password}`
   - `status: "success"` → `{token, user}` (students, or when OTP is turned off)
   - `status: "otp_required"` → `{temp_token, phone, email}` (masked). `temp_token` lives 5 minutes.
2. `POST /send-otp` `{temp_token, method: "whatsapp" | "email"}` → `{otp_token}`. One code per 45 s.
3. `POST /verify-otp` `{otp_token, code}` → `{token, user}`. 5 wrong codes and the code is dead; codes are single-use and expire after 10 minutes.

Send the token on every other call: `Authorization: Bearer <token>`.

Tokens (`v2.…`) expire after 30 days by default (`api.tokenTtl`). Changing the password signs out every device; the endpoints that change it return a fresh `token` the app should store. On any `401`, drop the token and go back to sign-in.

| Method | Path | Roles | Purpose |
|---|---|---|---|
| GET | `/me` | all | Current user, role, school, year (students also get class/section). `legacy_token: true` means call `/token/refresh`. |
| POST | `/token/refresh` | all | New token; the old one is revoked. |
| POST | `/logout` | all | Revokes this token. |
| POST | `/profile/password` | all | `{current_password, new_password}` (min 6) → new `token`. |
| GET | `/years` | all | `{current_year, years[]}` for the year switcher. |

## Screen → endpoint map

### Sign in / OTP
`POST /login`, `POST /send-otp`, `POST /verify-otp` (above).

### Admin home
- `GET /dashboard` → `data`: `total_students`, `enrolled_students`, `total_teachers`, `total_classes`, `pending_registrations`, `new_students_this_month`, `attendance_today {recorded, present, rate}`, `school_name`, `current_year`; plus `app_titles` (configurable labels).
- `GET /years` for the school/year chip.

### Students list
- `GET /students?q=&class_id=&section_id=` → `students[]` (`student_id, name, phone, sex, activate, class_id, class_name, section_id, section_name, image_url`), `classes[]`, `sections[]`. `q` matches name, phone or student number.
- `GET /classes` → classes with nested `sections[]` and `students_count` (filter chips).
- `POST /students/create` `{name, class_id, phone?, sex?}` → `student_id` (admin)
- `POST /students/edit/{id}` `{name, class_id, phone?, sex?}` (admin)
- `POST /students/delete/{id}` (admin)

### Student profile
- `GET /students/{id}` → `student` (details, `image_url`, class/section, `qr_payload`), `guardian {name, phone}`, `attendance {rate, records[10]}`, `results {average, grade, passed_count, subjects_count}`, `finance {total, paid, due}`.
- `POST /students/upload_photo` multipart `student_id`, `photo` (JPG/PNG/WebP ≤ 5 MB) → `image_url`.

### QR scan
The QR on student cards (web-printed and the in-app digital ID) is the student number.
- Identify mode: `GET /students/identify/{id}` → student details + last 10 attendance records.
- Attendance mode: `POST /attendance/scan` `{qr, status?: 1|2|3|4, date?}` → `student`, `attendance {date, status, recorded_at}`, `recent {rate, records}`. Call again with `status: 3` for "change to late".

### Attendance
- `GET /attendance?class_id=&section_id=&date=YYYY-MM-DD` → `students[] {student_id, name, image_url, status|null, notes}`, `summary {present, absent, late, excused, total}`, `saved`, `statuses[]`.
- `POST /attendance/save` `{class_id, section_id?, date, records: {"<student_id>": status}, notes?: {"<student_id>": "..."}}`. Status: `1` present, `2` absent, `3` late, `4` excused. Only students enrolled in that class are written.

### Marks entry
- `GET /academic/marks/options` → `classes`, `sections`, `subjects`, `current_year`
- `GET /academic/marks/list?class_id=&section_id=&subject_id=` → `distribution[] {name, max_mark}` (the columns), `students[] {student_id, student_name, marks_json, total_obtained, total_possible, comment}`
- `POST /academic/marks/save` `{class_id, section_id, subject_id, marks: [{student_id, scores: {"<component>": n}, total_possible, comment?}]}`

### Registration requests
- `GET /registrations?status=pending|approved|rejected` → `requests[]`, `counts {pending, approved, rejected}` (admin, super admin)
- `POST /registrations/approve/{id}` → creates the student and sends the WhatsApp welcome
- `POST /registrations/reject/{id}`

### Finance
- `GET /finance/invoices?status=all|paid|partial|unpaid` → `invoices[]` (each with `payment_state`), `summary {total, collected, remaining, count, paid, partial, unpaid}`, `currency`
- `GET /finance/summary` → the `summary` alone
- `GET /finance/invoice/{id}/print-link` → `{url, expires_at}`; open `url` in the browser to print / save as PDF (valid 10 minutes).

### Account
- `GET /profile`, `POST /profile/update` `{name, username, email, phone, password?}` (students: `phone`, `password` only). Returns a new `token` when the password changes.
- `POST /profile/password`, `POST /logout`, `GET /years`.

### Teacher home
- `GET /teacher/schedule?date=YYYY-MM-DD` (or `?day=monday`) → `lessons[] {subject, class, section, start, end, students_count}`, `current_index` (lesson happening now, or null)
- `GET /teacher/classes` → subjects the teacher teaches with class and sections (for "my classes" and to pre-fill attendance/marks)
- `GET /homework?upcoming=1` → the teacher's homework
- `POST /homework/create` `{class_id, subject_id, title, description?, date}` (teacher: own subjects only)
- `POST /homework/delete/{id}`

### Student home and digital ID
- `GET /student/home` → `card` (name, school, year, class, section, `image_url`, `qr_payload`), `stats {attendance_rate, average, grade, upcoming_homework}`, `homework[]`
- `GET /student/id-card` → `card`
- `GET /student/homework?upcoming=1`, `GET /student/schedule`, `GET /student/attendance?limit=30`, `GET /student/invoices`

### Student results
- `GET /student/results?year=` → `subjects[] {name, teacher_name, total_obtained, total_possible, percent, passed, components[] {name, mark}}`, `average`, `grade`, `passed_count`, `subjects_count`, `components[]` (names for the period tabs)
- `GET /student/results/print-link` → `{url}` printable marksheet (save as PDF).

### Super admin home
- `GET /superadmin/overview` → `stats {schools, cities, admins, teachers, students}`, `pending_school_requests`, `pending_student_requests`, `toggles {whatsapp_otp_enabled, maintenance_mode}`
- Toggle: `POST /superadmin/settings/update` `{settings: {"whatsapp_otp_enabled": "true"|"false", "maintenance_mode": "true"|"false"}}`
- `GET /superadmin/school-requests`, `POST /superadmin/school-requests/approve/{id}`, `POST /superadmin/school-requests/reject/{id}`
- Management (unchanged): `/superadmin/cities`, `/superadmin/schools`, `/superadmin/admins`, `/superadmin/settings` with `create`, `edit/{id}`, `delete/{id}`.

## Not provided by the backend yet

- **Notifications** (bell icon): there is no notifications table or push service.
- **Homework hand-in counts** ("21 of 30 handed in"): homework has no submissions table.
- **Calling a guardian**: `guardian.phone` is returned when the student has a linked parent account; most students currently have none, so fall back to the student's `phone`.

## Server configuration (.env)

```
api.tokenSecret = <long random string>   # required in production
api.tokenTtl = 2592000                   # seconds, default 30 days
api.legacyCompat = true                  # accept old never-expiring tokens and unauthenticated invoice links
```

Run `php spark migrate` to create `api_token_revocations` (logout). Without it, revocations fall back to the cache.

`api.legacyCompat` keeps app builds released before this change working. Set it to `false` once everyone has updated: old tokens were signed with a key that is in the source code, so anyone with the code can forge them.
