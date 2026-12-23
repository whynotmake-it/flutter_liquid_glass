import { pluginFramesTexts } from '@astrojs/starlight/expressive-code';
import { codeLinks } from './src/plugins/code-links.mjs';
import { codeThemes } from './src/plugins/code-theme.mjs';

pluginFramesTexts.overrideTexts(undefined, { copyButtonCopied: 'Copied' });

export default {
  themes: codeThemes,
  minSyntaxHighlightingColorContrast: 4.5,
  plugins: [codeLinks()],
  defaultProps: { overridesByLang: { 'dart': { showLineNumbers: false } } },
  useStarlightUiThemeColors: false,
  styleOverrides: {
    frames: {
      tooltipSuccessBackground: 'var(--edge)',
      tooltipSuccessForeground: 'var(--edge-ink)',
    },
    textMarkers: {
      lineMarkerAccentWidth: '3px',
      markBackground: 'var(--edge-wash)',
      markBorderColor: 'var(--edge)',
      insBackground: 'var(--edge-wash)',
      insBorderColor: 'var(--edge)',
      delBackground: 'var(--red-wash)',
      delBorderColor: 'var(--red)',
    },
  },
};
