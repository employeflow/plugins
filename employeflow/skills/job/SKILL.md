---
name: job
description: "Do one job by its Employeflow playbook / Eine Aufgabe nach Anleitung: inbox replies (E-Mails beantworten), inbox sorting (Postfach), invoices (Rechnungen), payment reminders (Mahnungen), quotes (Angebote), receipts (Belege), lead follow-up (Anfragen), meeting prep, meeting notes (Protokoll), morning brief, weekly report (Wochenbericht), social posts, social media, content pipeline, research brief (Recherche), SEO, ads (Werbung), email marketing (Newsletter), customer service (Kundenservice), CRM, office (Büro), reception and bookings (Termine). /employeflow:job <name>"
---

# Employeflow: one job

The job playbooks come from Employeflow, not from this plugin (0.36.0). This skill fetches the right one and you follow it.

1. **Which job.** The name after the command (`/employeflow:job mahnungen`), or the job the task or the person asks
   for. The names: `ads-manager`, `angebote`, `content-pipeline`, `crm-data`, `customer-service`, `email-marketing`,
   `inbound-sales`, `inbox-replies`, `inbox-sorter`, `invoices`, `lead-follow-up`, `mahnungen`, `meeting-notes`,
   `meeting-prep`, `morning-brief`, `office`, `office-coordination`, `receipts`, `reception`, `research-brief`, `seo`,
   `social-media`, `social-posts`, `weekly-report`. Not clear which one: ask once, in one line.
2. **Fetch it.** Call `employeflow_job_skill` with `name`, and with `team` and `as_employee` from `.employeflow.json`
   in this folder (outside an employee's folder: the team and employee the person names). Follow the text it returns
   exactly as written, with all its rules (drafts only, the owner's yes before anything goes out).
3. **If that call fails** (refused, professional secrecy, no connection, not signed in): don't do that job. Say in
   one line which job couldn't be read and the reason the answer gave, and stop.
