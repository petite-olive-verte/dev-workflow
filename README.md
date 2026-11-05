# dev-workflow

Mon workflow de développement avec Claude Code, versionné.

Il s'appuie sur les skills de [Matt Pocock](https://github.com/mattpocock/skills) et ajoute mes règles :
une epic par lot d'issues, des validations humaines, des tests à trois niveaux, une PR liée à son issue,
un board qui suit le travail.

## Contenu

| Chemin | Rôle |
|---|---|
| `skills/setup-dev-workflow/SKILL.md` | Le skill qui installe le workflow dans un repo (`CLAUDE.md`, template de PR, template d'issue). C'est aussi la **seule source** des règles. |
| `templates/claude/` | Les garde-fous outillés, à copier dans `.claude/` du repo cible : hooks (`guard-validation.sh`, `welcome.sh`, `format.sh`), skills `open-pr` et `epic-end` avec leurs scripts de vérification (`pr-check.sh`, `epic-sweep.sh`). Le skill `setup-dev-workflow` les installe. |

## Le flow en bref

1. **Une fois par repo** : `setup-dev-workflow`, puis `setup-matt-pocock-skills`.
2. **Par epic** : `grill-with-docs` sur le lot, `to-tickets` si le découpage est mauvais, une branche `epic/<slug>`, des fixtures pour tester sur dev.
3. **Par issue** : `implement` (TDD, `code-review` ; la mutation se joue une fois par epic, sauf hors epic), arrêt avant commit, PR « Closes #N » vers l'epic, sans CI ; plusieurs issues indépendantes peuvent se mener en parallèle.
4. **Fin d'epic** : récap, procédure de test, recette à cases à cocher, accord avant le merge.
5. **Toutes les 2 ou 3 epics** : `improve-codebase-architecture`.

Les détails, les agents délégués (D1 à D3) et les règles de test, de board et de preuve sont dans le skill.

## Installer

```bash
git clone git@github.com:petite-olive-verte/dev-workflow.git ~/Dev/dev-workflow
ln -s ~/Dev/dev-workflow/skills/setup-dev-workflow ~/.claude/skills/setup-dev-workflow
```

Puis, dans un repo : `/setup-dev-workflow`.

## Mettre à jour

On modifie `skills/setup-dev-workflow/SKILL.md` dans ce repo, jamais la copie de `~/.claude/skills/`
(un lien symbolique les confond). On commite et on pousse.
