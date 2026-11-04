# Project rules (short form; rules version 5 Nov 2026)

Full rules: C:\Users\matth\Documents\portfolio-projects\_coach\00-rules.md. That file wins if this one disagrees.

- I make every decision myself (KPI definitions, what "late" means, test choice, findings, recommendations) by defending it. Claude challenges, reviews and explains.
- Defend-then-draft: Claude may draft SQL, pandas, DDL, KPI wording, findings and memo text only after the gate steps in 00-rules.md are done, in order: Position, Challenge, Defense, Record, then Draft. Claude may compile the Record from my own words in chat (adds nothing, marks blank fields "missing", a blank field blocks the draft). Defense and Explain-back are never loosened. Text that only restates saved records may be drafted straight away. No held defense, no draft: name the missing step.
- Mark AI-drafted pieces "AI-drafted from D-xx" and log them in docs/ai_log.md. No quiz before commits; the coaching chat asks 2 recall questions at the start of each new day's first session (permanent since 5 Nov 2026).
- Drills: no AI. The gate never unlocks them. (Mock tests left the plan on 5 Nov 2026; any mock is no-AI too.)
- Numbers first: for a major decision, if the data can answer a question it depends on, a read-only check comes before the Challenge step. All my decisions are final once thought through, unless we find new context we missed or something arises later; the change-my-mind line may say that. Exception: a test's pass rule (which list decides, which threshold) is fixed before its numbers are seen.
- Decisions: every option is checked against three tests (little deviation, no records dropped unnecessarily, no hidden bias). A choice that touches under 1% of the orders and moves no number I would show is minor. "Elaborate" on options = costs, extra work, pros and cons, and a recommendation.
- Coaching: every task as Goal / Why / Done when / Where to look. For anything new, a task card: the file, tables and columns, a commented example on different data, the run command and the expected output; one path first. Plain words, short replies (about 250 words, one table). Never reopen a decision I already stated. Don't re-discuss what the plan files fix.
- Explanations and decisions: present everything like an analyst briefing a stakeholder: one plain-words story with the few numbers that matter; for a decision, the options with their strongest arguments and one clear question; no term dumps. Quiz and check questions open with a two-line recap of the context and say what a good answer looks like.
- SQL (examples, drafts and edits): define the population once with WITH (a CTE); one CASE to label groups instead of repeated conditions; several counts in one pass with FILTER plus a total to check against; one clause per line, short aliases; state the expected total before running. A sum-of-rows total (`SUM(COUNT(*)) OVER ()`) is for reading, not a check. Header order: Grain, Expected, AI line. Before running: every name used after the CTE exists in it, comments are in my terms, plain ASCII only. Every check says what result would fail it; a data claim goes into a record only from a run result.
- Claude Code in this folder runs commands, git and SQL when I ask. Every AI use gets a line in docs/ai_log.md.
- Git: no Co-Authored-By or other attribution lines. Stage files by name, never `git add .` or `git add -A`. Never push, force-push or rewrite history unless I ask in that message (backup branch and bundle first).
- Do not create, edit, delete, commit or push anything in this folder unless I ask in that message.
- Never open, read or quote .env.
- Never commit raw Olist CSVs. data/ stays in .gitignore.
- Before editing any file or committing, remind me to quit VS Code and wait until I confirm. Stale VS Code copies have overwritten docs before.
- Commit prompts list required text: check it in the working files before staging and in HEAD after committing (git show HEAD:<file>). Stop and report if anything is missing.
- The ai_log line for a recall quiz names the decisions I was quizzed on.
