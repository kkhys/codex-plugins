#!/usr/bin/env bash
set -euo pipefail

# Codex shows the model a skill's name and path and nothing else, and reads
# three frontmatter keys. A key it does not read fails without any error: a
# when_to_use or an allowed-tools written out of habit does nothing. A role
# has no definition Codex loads either, so a role file is plain markdown that
# the table in rules.md must name.

TEST_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
readonly TEST_DIR
readonly PLUGIN_DIR="${TEST_DIR}/.."
readonly SKILLS_DIR="${PLUGIN_DIR}/skills"
readonly RULES="${SKILLS_DIR}/mode/rules.md"
readonly MAX_DESCRIPTION_CHARS=1024
# Names Codex already uses for its bundled skills and slash commands.
readonly BUILTIN_NAMES='review init goal plan compact imagegen openai-docs skill-creator skill-installer review-agent'
readonly ROLE_FILES=(mode/agents/verifier.md mode/agents/comment-reviewer.md pr-qa/agents/qa-recorder.md)

pass_count=0
fail_count=0

check() {
  local name="$1" expected="$2" actual="$3"
  if [[ "${expected}" == "${actual}" ]]; then
    pass_count=$((pass_count + 1))
    echo "ok   ${name}"
  else
    fail_count=$((fail_count + 1))
    echo "FAIL ${name}"
    echo "  expected: ${expected}"
    echo "  actual:   ${actual}"
  fi
}

frontmatter() {
  awk 'NR == 1 && /^---$/ { on = 1; next } on && /^---$/ { exit } on' "$1"
}

# The value of a one-line key, without the quotes YAML strips.
scalar() {
  sed -n "s/^$2: *//p" <<< "$1" | head -n 1 | sed "s/^'\(.*\)'$/\1/; s/^\"\(.*\)\"$/\1/"
}

yaml_string() {
  sed -n "s/^  $2: *\"\(.*\)\"$/\1/p" "$1" | head -n 1
}

skill_count=0
for file in "${SKILLS_DIR}"/*/SKILL.md; do
  skill_count=$((skill_count + 1))
  dir="$(basename "$(dirname "${file}")")"
  front="$(frontmatter "${file}")"
  name="$(scalar "${front}" name)"
  description="$(scalar "${front}" description)"
  metadata="${SKILLS_DIR}/${dir}/agents/openai.yaml"

  check "${dir}: the name is the directory" "${dir}" "${name}"
  check "${dir}: the name is one or two lowercase words" \
    'yes' "$([[ "${name}" =~ ^[a-z]+(-[a-z]+)?$ ]] && echo yes || echo no)"
  check "${dir}: the name does not open with an -ing word" \
    'no' "$([[ "${name%%-*}" == *ing ]] && echo yes || echo no)"
  check "${dir}: the name is not one Codex uses" \
    'no' "$(grep -qw -- "${name}" <<< "${BUILTIN_NAMES}" && echo yes || echo no)"
  check "${dir}: a description is there, on one line" \
    'yes' "$([[ -n "${description}" && "${description}" != [\>\|]* ]] && echo yes || echo no)"
  check "${dir}: the description fits ${MAX_DESCRIPTION_CHARS} characters and has no angle bracket (is ${#description})" \
    'yes' "$( ((${#description} <= MAX_DESCRIPTION_CHARS)) && [[ "${description}" != *[\<\>]* ]] && echo yes || echo no)"
  check "${dir}: no key Codex does not read" \
    '' "$(grep -E '^[A-Za-z_-]+:' <<< "${front}" | grep -vE '^(name|description|metadata):' || true)"
  # shellcheck disable=SC2016  # the pattern names literal placeholders
  check "${dir}: nothing Codex would have to substitute is left in the body" \
    '' "$(grep -nE '\$ARGUMENTS|\$\{CLAUDE_[A-Z_]+\}|!`' "${file}" || true)"

  check "${dir}: agents/openai.yaml names the skill for the picker" \
    'yes' "$([[ -n "$(yaml_string "${metadata}" display_name)" ]] && echo yes || echo no)"
  short="$(yaml_string "${metadata}" short_description)"
  check "${dir}: its short description is 25 to 64 characters (is ${#short})" \
    'yes' "$( ((${#short} >= 25 && ${#short} <= 64)) && echo yes || echo no)"
  check "${dir}: its default prompt mentions the skill" \
    '1' "$(yaml_string "${metadata}" default_prompt | grep -cF -- "\$${name}" || true)"

  # The hook loads mode, so the list must not offer it a second time. Any
  # other skill left out of the list could not be reached from the entry
  # skill's table.
  hidden="$(grep -c '^  allow_implicit_invocation: false$' "${metadata}" || true)"
  if [[ "${dir}" == 'mode' ]]; then
    check 'mode: it is kept out of the skill list' '1' "${hidden}"
  else
    check "${dir}: it stays in the skill list" '0' "${hidden}"
  fi
done
check 'there are skills to check' 'yes' "$( ((skill_count >= 5)) && echo yes || echo no)"

# A plugin cannot ship an agent definition: a role is a file the kickoff has
# the subagent read. Frontmatter there would be read as text.
for role in "${ROLE_FILES[@]}"; do
  file="${SKILLS_DIR}/${role}"
  check "${role}: the role file is there and is plain markdown" \
    '# ' "$(head -c 2 "${file}" 2> /dev/null || true)"
  from_mode="$([[ "${role}" == mode/* ]] && echo "${role#mode/}" || echo "../${role}")"
  check "${role}: the table in rules.md names it" \
    '1' "$(grep -c "^  | [^|]* | \`${from_mode}\` | " "${RULES}" || true)"
done
check 'no role file is left out of the list above' \
  "${#ROLE_FILES[@]}" "$(find "${SKILLS_DIR}" -path '*/agents/*.md' | wc -l | tr -d ' ')"

# shellcheck disable=SC2016  # the backticks are markdown, not a substitution
check 'the verifier is the one role given an effort, and is started without worker.md' \
  '| 検証役 | `agents/verifier.md` | 付けない | `high` |' \
  "$(grep -E '^  \| [^|]* \| `[^`]*` \| [^|]* \| `[a-z]+` \|' "${RULES}" | sed 's/^  //' || true)"
check 'the comment reviewer is told to use the shell for reading only' \
  '1' "$(grep -c 'shell は、渡された範囲を読み、名前をたどるためだけに使う' "${SKILLS_DIR}/mode/agents/comment-reviewer.md" || true)"
check 'the QA recorder is told not to ask the user' \
  '1' "$(grep -c 'ユーザーに質問する道具を使わない' "${SKILLS_DIR}/pr-qa/agents/qa-recorder.md" || true)"

echo
echo "${pass_count} passed, ${fail_count} failed"
[[ "${fail_count}" -eq 0 ]]
