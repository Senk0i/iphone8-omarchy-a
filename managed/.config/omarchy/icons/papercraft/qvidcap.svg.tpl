<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">
  <title>Qt V4L2 video capture</title>
  <desc>A video camera from the side: a body in the main color, a pale lens barrel to the right with a dark lens and a glint, two film reels on top in the highlight, and a red record light, each piece with a hard shadow. Drawn for the halftone rice.</desc>
  <defs>
    <linearGradient id="main" x1="0" y1="0" x2="1" y2="1">
      <stop stop-color="{{ icon_main }}"/>
      <stop offset="1" stop-color="{{ icon_main_end }}"/>
    </linearGradient>
  </defs>
  <circle cx="160" cy="150" r="58" fill="{{ icon_shadow }}" transform="translate(0 8)"/>
  <circle cx="160" cy="150" r="58" fill="{{ icon_mark }}"/>
  <circle cx="160" cy="150" r="18" fill="{{ icon_shadow }}"/>
  <circle cx="284" cy="160" r="48" fill="{{ icon_shadow }}" transform="translate(0 8)"/>
  <circle cx="284" cy="160" r="48" fill="{{ icon_mark }}"/>
  <circle cx="284" cy="160" r="15" fill="{{ icon_shadow }}"/>
  <path d="M352 268L452 214V386L352 332Z" fill="{{ icon_shadow }}" transform="translate(0 8)"/>
  <path d="M352 268L452 214V386L352 332Z" fill="{{ icon_paper }}"/>
  <rect x="64" y="208" width="300" height="184" rx="18" fill="{{ icon_shadow }}" transform="translate(0 8)"/>
  <rect x="64" y="208" width="300" height="184" rx="18" fill="url(#main)"/>
  <circle cx="214" cy="300" r="56" fill="{{ icon_paper }}"/>
  <circle cx="214" cy="300" r="38" fill="{{ icon_body }}" stroke="{{ icon_edge }}" stroke-width="3"/>
  <circle cx="214" cy="300" r="20" fill="{{ icon_ink }}" opacity=".55"/>
  <circle cx="200" cy="286" r="8" fill="{{ icon_paper }}"/>
  <circle cx="104" cy="244" r="12" fill="{{ icon_red }}"/>
</svg>
