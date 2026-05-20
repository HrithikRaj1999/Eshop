# 81 — Design System Tokens

Read AGENTS.md first and follow strictly.

## Feature
Brand design tokens — color, typography, spacing, motion, radius, shadow.

## Sub-Feature / Component
CSS custom properties in `index.css` + Tailwind v4 `@theme` block; light + dark themes; intentional palette (NOT generic Tailwind defaults).

## Pre-requisites
- Completed: 80

## Implementation Steps
1. Choose a visual direction (NOT generic dashboard look). Suggested for ecommerce: **Editorial / magazine** with bold serif headings + sans body, OR **Light luxury** with high contrast minimal palette + accent gold.
2. Pick palette in OKLCH (better perceptual uniformity than HSL). Example tokens:
   ```css
   @theme {
     --color-bg: oklch(99% 0 0);
     --color-surface: oklch(97% 0 0);
     --color-surface-elevated: oklch(100% 0 0);
     --color-text: oklch(18% 0 0);
     --color-text-muted: oklch(50% 0 0);
     --color-accent: oklch(68% 0.18 250);
     --color-accent-foreground: oklch(98% 0 0);
     --color-success: oklch(70% 0.15 140);
     --color-warning: oklch(75% 0.15 80);
     --color-danger: oklch(60% 0.20 25);

     --text-base: clamp(1rem, 0.92rem + 0.4vw, 1.125rem);
     --text-hero: clamp(2.5rem, 1rem + 6vw, 6rem);

     --space-section: clamp(3rem, 2rem + 4vw, 8rem);

     --radius-sm: 6px;
     --radius-md: 10px;
     --radius-lg: 16px;

     --duration-fast: 150ms;
     --duration-normal: 300ms;
     --ease-out-expo: cubic-bezier(0.16, 1, 0.3, 1);
   }
   ```
3. Dark theme via `[data-theme="dark"]` selector — both light + dark intentional, not just inverted.
4. Typography: Pair Inter (sans) with Fraunces or Playfair (serif headings). Subset + preload.
5. Document tokens in `frontend/src/styles/README.md`.

## Files to Create / Modify
- `frontend/src/index.css`
- `frontend/src/styles/tokens.css`
- `frontend/src/styles/typography.css`
- `frontend/src/styles/README.md`
- `frontend/public/fonts/` (woff2 subset files)

## Visual Reference
@prompt_material/81-design-system.png (TBD — produce Figma board with palette + type ramp)

## Testing
- **Manual**: storybook-style page renders all tokens visually.

## Done When
- [ ] Palette in OKLCH committed.
- [ ] Type ramp set.
- [ ] Light + dark both intentional (not auto-invert).
- [ ] Fonts preloaded, no FOUT.
- [ ] No generic "Tailwind template" look.
