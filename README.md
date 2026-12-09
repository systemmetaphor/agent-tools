# agent-tools

Open source prompts and skills for Claude and other AI agents.

Each tool is packaged as an [Agent Skill](https://docs.claude.com/en/docs/agents-and-tools/agent-skills/overview): a folder with a `SKILL.md` file and optional supporting files. The same folder works in Claude Code, the Claude apps and the Claude API. Agents that do not support skills can use `SKILL.md` as a plain prompt.

## Available skills

| Skill | What it does |
|---|---|
| [`crypto-audit`](plugins/crypto-audit/skills/crypto-audit/SKILL.md) | Read-only audit of every use of cryptography in a codebase (Java, C#, Python, Node.js/TypeScript, plus config and infrastructure). Rates the application Weak, Average or Strong, flags what is not quantum-safe and lists the changes that raise the rating most. |

### crypto-audit

- Trigger it by asking, for example: "Audit the cryptography in this repository" or "How ready is this codebase for post-quantum cryptography?"
- Works read-only: it never changes code.
- Loads language guidance only for languages the codebase actually uses (`languages/*.md`), to keep context small.
- Delivers: overall rating, coverage, a per-area summary table, a findings table with file and line, the top five fixes, open questions and a library inventory.
- Never prints secrets it finds; it reports file and line only.

## Repository layout

```
.claude-plugin/marketplace.json          Claude Code plugin marketplace
plugins/<plugin>/.claude-plugin/plugin.json
plugins/<plugin>/skills/<skill>/SKILL.md  The skill itself
plugins/<plugin>/skills/<skill>/...       Supporting files the skill loads on demand
scripts/package-skill.sh                 Builds a .zip of a skill for upload
```

## Installing a skill

### Claude Code: as a plugin (recommended)

The repository is a Claude Code plugin marketplace. In Claude Code, run:

```
/plugin marketplace add systemmetaphor/agent-tools
```

```
/plugin install crypto-audit@agent-tools
```

Restart Claude Code if asked. Update later with `/plugin marketplace update agent-tools`.

### Claude Code: copy the folder

Personal skill, available in every project:

```bash
git clone https://github.com/systemmetaphor/agent-tools.git
```

```bash
mkdir -p ~/.claude/skills && cp -r agent-tools/plugins/crypto-audit/skills/crypto-audit ~/.claude/skills/
```

Project skill, shared with your team through git: copy the folder to `.claude/skills/crypto-audit/` in the project instead.

Claude Code discovers skills at startup. Check with `/skills` or ask "What skills do you have?".

### Claude.ai and Claude Desktop

Skills need code execution, available on Pro, Max, Team and Enterprise plans.

1. Build the zip:

   ```bash
   scripts/package-skill.sh crypto-audit
   ```

   This creates `dist/crypto-audit.zip` with the `crypto-audit/` folder at its root. You can also zip the folder by hand; `SKILL.md` must be inside the top-level folder.
2. In Claude, open **Settings > Capabilities** and make sure code execution is on.
3. Under **Skills**, choose **Upload skill** and select the zip.
4. Turn the skill on. Claude uses it when a request matches its description.

On Team and Enterprise plans, an owner may need to enable skills for the organization first.

### Claude API

Upload the skill folder through the Skills API (`/v1/skills`) and reference it in the `container` parameter of a Messages request with the code execution tool. See [Using Agent Skills with the API](https://docs.claude.com/en/api/skills-guide).

### Other agents

Paste the body of `SKILL.md` (below the `---` front matter) as the prompt, and make the `languages/` files available to the agent next to it.

## Contributing

1. Add a plugin folder under `plugins/` with `.claude-plugin/plugin.json` and one or more skills under `skills/`.
2. Give each skill a `SKILL.md` with `name` and `description` front matter. The description decides when Claude uses the skill: say what it does and when to use it.
3. Keep `SKILL.md` focused; move long reference material into separate files the skill reads on demand.
4. Add the plugin to `.claude-plugin/marketplace.json` and to the table above.
5. Open a pull request.

By contributing you agree that your contribution is licensed under the GPL-3.0-or-later.

## License

Copyright (C) 2026 System Metaphor

This program is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version.

This program is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the [LICENSE](LICENSE) file for details.
