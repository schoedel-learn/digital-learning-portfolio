#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

file="index.html"

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

require_fixed() {
  local needle="$1"
  local message="$2"
  if ! grep -Fq "$needle" "$file"; then
    fail "$message"
  fi
}

reject_fixed() {
  local needle="$1"
  local message="$2"
  if grep -Fq "$needle" "$file"; then
    fail "$message"
  fi
}

[[ -f "$file" ]] || fail "Missing index.html"

require_fixed '<h1>Barry Schoedel</h1>' "Missing portfolio heading"
require_fixed '<meta name="description" content="Learning design portfolio of Barry Schoedel' "Missing meta description"
require_fixed '<link rel="canonical" href="https://educatebarry.co/">' "Missing canonical URL"
require_fixed '<a class="skip-link" href="#main">Skip to main content</a>' "Missing skip link"
require_fixed '<a class="social-link" href="https://github.com/schoedel-learn" target="_blank" rel="noopener noreferrer">' "GitHub footer link is not the exact expected link"
require_fixed '<a class="social-link" href="https://www.linkedin.com/in/barrypschoedel" target="_blank" rel="noopener noreferrer">' "LinkedIn footer link is not the exact expected link"
reject_fixed 'id="projects-index"' "Project index menu should stay removed"
reject_fixed 'Back to project index' "Stale project index back link should be removed"
require_fixed 'src="images/optimized/LearnCAT-view-1200.webp"' "LearnCAT primary image is not using the optimized local asset markup"
require_fixed 'src="images/optimized/hosty-tutor-session-1200.webp"' "Hosty Tutor image is not using the optimized local asset markup"
require_fixed 'id="hosty-tutor"' "Missing Hosty Tutor project section"
require_fixed 'alt="LearnCAT course page view"' "LearnCAT primary image alt text is missing"
require_fixed 'family heritage research connected to Germany and the Schoedel family name' "Socio-cultural portfolio item is missing the Schoedel Germany heritage framing"

for slug in hosty-tutor learncat cyril-ocia lxpython xapi-monitor carmelito drm linux-terminal sociocultural-history; do
  require_fixed "id=\"$slug\"" "Missing project section id: $slug"
done

reject_fixed 'href="#"' "Found placeholder project links"
reject_fixed 'via.placeholder.com' "Found placeholder images"
reject_fixed 'your-actual-' "Found placeholder social profile handles"
reject_fixed '[Insert your 2024-2026 citation here]' "Found inline citation placeholders"
reject_fixed '[Note: Insert the specific 2024-2026 APA citations' "Found references placeholder note"
reject_fixed '<a href="#"' "Found legacy placeholder anchors"
reject_fixed '<img src="https://via.placeholder.com/' "Found old placeholder image tags"
reject_fixed '<section class="reader-guide"' "Found interview-team notification block"
reject_fixed 'For interview teams' "Found interview-team notification heading"
reject_fixed 'Interview summary' "Found internal interview-summary label"

placeholder_count=$(grep -Fc '<div class="portfolio-logo-placeholder" aria-hidden="true">' "$file" || true)
[[ "$placeholder_count" -eq 0 ]] || fail "Expected no non-clickable placeholder panels, found $placeholder_count"

python3 - "$file" <<'PY'
import os, re, sys
path = sys.argv[1]
raw = open(path, encoding="utf-8").read()
articles = re.findall(r'<article class="project-card[^>]*>', raw)
assert len(articles) == 9, f"Expected 9 project cards, found {len(articles)}"
imgs = re.findall(r'<img\b[^>]*>', raw)
assert len(imgs) == 25, f"Expected 25 project images, found {len(imgs)}"
for tag in imgs:
    src = re.search(r'src="([^"]+)"', tag).group(1)
    assert not src.startswith("http"), f"External image src: {src}"
    assert os.path.exists(src), f"Missing image file: {src}"
    assert 'alt="' in tag, f"Missing alt text: {src}"
    assert 'width="' in tag and 'height="' in tag, f"Missing image dimensions: {src}"
print("PASS: project markup, image files, dimensions, alt text verified")
PY

printf 'PASS: portfolio launch checks passed\n'
