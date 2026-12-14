// Theme tokens are RGB triplets applied as CSS variables on <html>.
// Tailwind colours (bg-surface, text-accent, …) read these variables,
// and charts read the same values through `themeColors()`.

export const THEMES = {
  dark: {
    label: 'Charcoal',
    description: 'Default dark charcoal',
    bg: '11 13 12',
    surface: '20 23 22',
    raised: '29 33 31',
    line: '44 49 47',
    fg: '240 243 241',
    muted: '160 168 164',
    subtle: '104 112 108',
  },
  midnight: {
    label: 'Midnight',
    description: 'True black, great for OLED',
    bg: '0 0 0',
    surface: '12 13 13',
    raised: '21 23 22',
    line: '36 40 38',
    fg: '242 244 243',
    muted: '150 158 154',
    subtle: '96 104 100',
  },
  light: {
    label: 'Daylight',
    description: 'Bright theme for outdoor use',
    bg: '242 244 241',
    surface: '255 255 255',
    raised: '236 240 236',
    line: '218 224 218',
    fg: '17 22 19',
    muted: '82 92 86',
    subtle: '130 140 134',
  },
}

export const ACCENTS = {
  cricket: { label: 'Cricket green', accent: '34 197 94', light: '22 150 70' },
  turf: { label: 'Turf', accent: '74 222 128', light: '21 128 61' },
  lime: { label: 'Lime', accent: '163 230 53', light: '77 124 15' },
}

const STATUS = { warn: '245 176 65', danger: '239 83 80', info: '96 165 250' }

export function applyTheme(themeKey = 'dark', accentKey = 'cricket') {
  const t = THEMES[themeKey] || THEMES.dark
  const a = ACCENTS[accentKey] || ACCENTS.cricket
  const root = document.documentElement
  const accent = themeKey === 'light' ? a.light : a.accent
  const vars = { ...t, accent, 'accent-fg': themeKey === 'light' ? '255 255 255' : '6 20 11', ...STATUS }
  Object.entries(vars).forEach(([k, v]) => {
    if (typeof v === 'string' && /^\d/.test(v)) root.style.setProperty(`--${k}`, v)
  })
  root.style.colorScheme = themeKey === 'light' ? 'light' : 'dark'
  root.dataset.theme = themeKey
  const meta = document.querySelector('meta[name="theme-color"]')
  if (meta) meta.setAttribute('content', `rgb(${t.bg.replaceAll(' ', ',')})`)
}

const rgb = (s, a = 1) => `rgba(${s.replaceAll(' ', ',')},${a})`

export function themeColors(themeKey = 'dark', accentKey = 'cricket') {
  const t = THEMES[themeKey] || THEMES.dark
  const a = ACCENTS[accentKey] || ACCENTS.cricket
  const accent = themeKey === 'light' ? a.light : a.accent
  return {
    accent: rgb(accent),
    accentSoft: rgb(accent, 0.18),
    fg: rgb(t.fg),
    muted: rgb(t.muted),
    subtle: rgb(t.subtle),
    line: rgb(t.line),
    surface: rgb(t.surface),
    raised: rgb(t.raised),
    warn: rgb(STATUS.warn),
    danger: rgb(STATUS.danger),
    info: rgb(STATUS.info),
    // pitch rendering
    turf: themeKey === 'light' ? '#cfe3c8' : '#14301f',
    turfDark: themeKey === 'light' ? '#b9d6b0' : '#0f2618',
    strip: themeKey === 'light' ? '#e3d3a8' : '#5c5236',
    stripLine: themeKey === 'light' ? '#ffffff' : '#e9e4d2',
  }
}
