/** Code in the colors light parts into, on the site's own grounds. */
const theme = (type, c) => ({
  name: `glass-${type}`,
  type,
  colors: {
    'editor.background': c.ground,
    'editor.foreground': c.ink,
    'editor.selectionBackground': c.select,
    'editorLineNumber.foreground': c.quiet,
    'terminal.background': c.ground,
    'terminal.foreground': c.ink,
    focusBorder: c.green,
  },
  tokenColors: [
    { settings: { foreground: c.ink, background: c.ground } },
    { scope: ['comment', 'punctuation.definition.comment'], settings: { foreground: c.quiet } },
    { scope: ['keyword', 'storage', 'storage.type', 'constant.language', 'variable.language'], settings: { foreground: c.violet } },
    { scope: ['keyword.operator', 'punctuation', 'meta.brace'], settings: { foreground: c.soft } },
    { scope: ['string', 'constant.other.symbol', 'markup.inline.raw'], settings: { foreground: c.green } },
    { scope: ['string variable', 'string.interpolated.expression', 'string.interpolated.expression variable'], settings: { foreground: c.ink } },
    { scope: ['constant.numeric', 'constant.character.escape', 'constant.other.color'], settings: { foreground: c.amber } },
    { scope: ['entity.name.type', 'entity.name.class', 'support.class', 'support.type', 'entity.name.tag', 'support.type.property-name'], settings: { foreground: c.blue } },
    { scope: ['entity.name.function', 'support.function', 'meta.function-call'], settings: { foreground: c.ink } },
    { scope: ['storage.type.annotation', 'meta.annotation'], settings: { foreground: c.quiet } },
    { scope: ['markup.inserted'], settings: { foreground: c.green } },
    { scope: ['markup.deleted'], settings: { foreground: c.red } },
    { scope: ['markup.heading'], settings: { foreground: c.ink, fontStyle: 'bold' } },
  ],
});

export const codeThemes = [
  theme('dark', {
    ground: '#182c27', ink: '#e6efeb', soft: '#a9bdb5', quiet: '#8ba39a', select: '#2c5145',
    violet: '#c0b0ff', green: '#7fdcbb', amber: '#f2c26b', blue: '#9ecbff', red: '#ff9a8b',
  }),
  theme('light', {
    ground: '#f1f5f3', ink: '#14231e', soft: '#4c6159', quiet: '#5d7269', select: '#cfe5dc',
    violet: '#5a3fb5', green: '#08694a', amber: '#8a5200', blue: '#1553a0', red: '#b3261e',
  }),
];
