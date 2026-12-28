---
name: morning-brief
description: "Morning brief: Employeflow job morning-brief"
---

# Employeflow: morning brief

This command stays so that a daily schedule set up before plugin 0.36.0 (`/employeflow:morning-brief`) keeps
working. The brief's playbook comes from Employeflow: call `employeflow_job_skill` with `name` `morning-brief`, and
`team` and `as_employee` from `.employeflow.json` in this folder, and follow the text it returns exactly as written.
If that call fails, don't write the brief: say in one line that the morning brief couldn't be read, with the reason
the answer gave, and stop.
