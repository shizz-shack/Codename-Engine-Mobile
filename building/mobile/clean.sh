set -euo pipefail
test -f project.xml
test -f source/funkin/mobile/Hitbox.hx
test -f building/mobile/deps.py
test -f .github/workflows/mobile-main.yml
paths=(
    'source/funkin/backend/shaders/OverlayShader.hx'
    'source/funkin/backend/shaders/WiggleEffect.hx'
    'source/funkin/editors'
    'source/funkin/menus/PlaytestingWarningSubstate.hx'
    'assets/data/editors'
    'assets/images/editors'
    'assets/sounds/editors'
    'assets/data/states/StageEditor.hx'
    'assets/images/menus/menuEditors.png'
    'assets/languages/*/Editors.xml'
    'assets/shaders/engine/charterGrid.frag'
    'assets/shaders/engine/characterPosGuide.frag'
    'assets/shaders/engine/editor*.frag'
    'assets/shaders/engine/colorPicker.frag'
)
if [[ "${GITHUB_ACTIONS:-}" == true ]]; then
    git rm --quiet --ignore-unmatch -r -- "${paths[@]}"
fi
