import iconRaw from '../assets/brand/romakase-icon.svg?raw';
import wordRaw from '../assets/brand/romakase-wordmark.svg?raw';

// Map the brand's Tokyo Night fills onto the live palette tokens so the mark
// follows the colour-scheme picker.
const tokenize = (svg: string) =>
  svg
    .replace(/<\?xml[^>]*>/, '')
    .replace(/<title>[^<]*<\/title>/, '')
    .replace(/<rect width="512" height="512" fill="#1a1b26"\/>/, '')
    .replace(/fill="#414868"/g, 'style="fill:var(--muted)"')
    .replace(/fill="#c0caf5"/g, 'style="fill:var(--bright-fg)"')
    .replace(/fill="#7aa2f7"/g, 'style="fill:var(--accent)"')
    .replace(/\swidth="\d+"\sheight="\d+"/, ' aria-hidden="true" focusable="false"');

export const brandIcon = tokenize(iconRaw).replace('viewBox="0 0 512 512"', 'viewBox="96 96 320 320"');
export const brandWord = tokenize(wordRaw);
