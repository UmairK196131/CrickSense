export const isEmail = (v) => /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(v.trim())
export const passwordIssues = (v) => {
  const issues = []
  if (v.length < 8) issues.push('at least 8 characters')
  if (!/[0-9]/.test(v)) issues.push('a number')
  if (!/[a-zA-Z]/.test(v)) issues.push('a letter')
  return issues
}
export const passwordStrength = (v) => {
  let s = 0
  if (v.length >= 8) s++
  if (v.length >= 12) s++
  if (/[0-9]/.test(v) && /[a-zA-Z]/.test(v)) s++
  if (/[^a-zA-Z0-9]/.test(v) || /[A-Z]/.test(v)) s++
  return s // 0..4
}
