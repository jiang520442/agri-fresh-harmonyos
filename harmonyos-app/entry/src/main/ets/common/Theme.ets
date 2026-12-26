export class Theme {
  static readonly BG: string = '#F3FAF5';
  static readonly BG_TINT: string = '#E7F6ED';
  static readonly SURFACE: string = '#FFFFFF';
  static readonly PRIMARY: string = '#2F9369';
  static readonly PRIMARY_DARK: string = '#1D6E4B';
  static readonly PRIMARY_DEEP: string = '#14553A';
  static readonly PRIMARY_LIGHT: string = '#E4F5EB';
  static readonly PRIMARY_SOFT: string = '#C9EBDA';
  static readonly MINT: string = '#A9E2C2';
  static readonly TEXT: string = '#17271E';
  static readonly TEXT_SUB: string = '#5D7266';
  static readonly TEXT_MUTED: string = '#93A79B';
  static readonly LINE: string = '#E3EFE8';
  static readonly ACCENT: string = '#EF6A4C';
  static readonly WARN: string = '#E7A03C';
  static readonly DANGER: string = '#DF5A4E';
  static readonly GLASS_STRONG: string = '#E6FFFFFF';
  static readonly GLASS: string = '#CCFFFFFF';
  static readonly GLASS_SOFT: string = '#99FFFFFF';
  static readonly GLASS_GREEN: string = '#CCE8F6EE';
  static readonly GLASS_BORDER: string = '#F2FFFFFF';
  static readonly SHADOW: string = '#141E6F4C';
  static readonly SHADOW_SOFT: string = '#0F1E6F4C';
  static readonly SHADOW_GREEN: string = '#402F9369';
}

export class Layout {
  static readonly SM: string = 'sm';
  static readonly MD: string = 'md';
  static readonly LG: string = 'lg';

  static breakpointOf(width: number): string {
    if (width >= 840) return Layout.LG;
    if (width >= 600) return Layout.MD;
    return Layout.SM;
  }

  static isWide(width: number): boolean {
    return width >= 600;
  }

  static isDesktop(width: number): boolean {
    return width >= 840;
  }

  static gridColumns(width: number, gap: number, minItem: number): number {
    const count = Math.floor((width + gap) / (minItem + gap));
    if (count < 1) return 1;
    if (count > 4) return 4;
    return count;
  }

  static contentWidth(width: number, maxWidth: number): number {
    const capped = width > maxWidth ? maxWidth : width;
    return capped - 32 > 320 ? capped - 32 : 320;
  }
}
