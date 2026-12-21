// The study, drawn: the scene from mockups/study/index.html as markup the web
// build mounts behind the hero (see study_scene_web.dart). The files, words
// and dossier are Flutter; this is only the room.
const studyMarkup = r'''<style>
.sls{position:absolute;inset:0;overflow:hidden;background:#030202;pointer-events:none;container:study/size}
.sls *{pointer-events:none}
.sls .st{position:absolute;left:50%;top:50%;width:max(100cqw,177.78cqh);aspect-ratio:16/9;transform:translate(-50%,-50%)}
@container study (max-aspect-ratio:1/1){.sls .st{width:max(100cqw,237cqh);top:56%}}
.sls svg{position:absolute;inset:0;width:100%;height:100%;display:block}
.sls .grain{opacity:1;will-change:transform}
.sls #dark{transition:opacity .2s}
.sls.lit #dark{opacity:0;animation:sl-flick 1.1s steps(1,end) forwards}
@keyframes sl-flick{0%{opacity:1}12%{opacity:.35}20%{opacity:.9}34%{opacity:.18}46%{opacity:.6}60%,100%{opacity:0}}
.sls #glare{opacity:1;transition:opacity 1.4s 1.2s}.sls.lit #glare{opacity:0}
.sls .blinds{opacity:0;transition:opacity 2.6s 1.4s}.sls.lit .blinds{opacity:1}
.sls .beam{animation:sl-breathe 11s ease-in-out infinite alternate}@keyframes sl-breathe{to{opacity:.62}}
.sls .hand{transform-box:view-box;transform-origin:650px 592px;animation:sl-stroke 4.2s cubic-bezier(.45,0,.4,1) infinite}
@keyframes sl-stroke{0%,100%{transform:translate(-26px,9px) rotate(-1.5deg)}48%{transform:translate(34px,-4px) rotate(2deg)}}
.sls .lids{transform-box:fill-box;transform-origin:50% 50%;animation:sl-purr 4.2s ease-in-out infinite}
@keyframes sl-purr{0%,100%{transform:scaleY(1)}40%,58%{transform:scaleY(.28)}}
.sls .blink{transform-box:fill-box;transform-origin:50% 50%;animation:sl-blink 7.3s infinite}
@keyframes sl-blink{0%,95%,100%{transform:scaleY(1)}97%{transform:scaleY(.05)}}
.sls .ear{transform-box:fill-box;transform-origin:50% 100%;animation:sl-twitch 9s infinite}
@keyframes sl-twitch{0%,86%,92%,100%{transform:rotate(0)}88%{transform:rotate(-14deg)}90%{transform:rotate(6deg)}}
.sls .tail{transform-box:view-box;transform-origin:782px 566px;animation:sl-tail 6s ease-in-out infinite}
@keyframes sl-tail{0%,100%{transform:rotate(0)}50%{transform:rotate(7deg)}}
.sls .cat-body{transform-box:fill-box;transform-origin:50% 100%;animation:sl-breath 4.2s ease-in-out infinite}
@keyframes sl-breath{50%{transform:scale(1.012,1.03)}}
.sls .chest{transform-box:view-box;transform-origin:800px 640px;animation:sl-man 6.5s ease-in-out infinite}
@keyframes sl-man{50%{transform:translateY(-1.6px) scale(1.004)}}
.sls .ember{animation:sl-ember 3s ease-in-out infinite}@keyframes sl-ember{50%{opacity:.45}}
.sls .you{transform-box:view-box;transform-origin:800px 900px;animation:sl-sway 7s ease-in-out infinite}@keyframes sl-sway{50%{transform:skewX(-1.2deg) scaleY(1.01)}}
.sls .pupil{transform:translate(var(--px,0px),var(--py,0px));transition:transform .9s cubic-bezier(.16,1,.3,1)}
.sls.hold *{animation-play-state:paused!important}
@media(prefers-reduced-motion:reduce){.sls *{animation:none!important}.sls .blinds,.sls #glare{transition:none}}
</style><div class="st"><svg viewBox="0 0 1600 900" preserveAspectRatio="none" role="img" aria-label="A dark study. Behind a desk a man sits in a wingback chair, stroking a grey cat. Your shadow falls across the desk; the apps lie on it as case files.">
<defs>
 <linearGradient id="wall" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#0d0907"/><stop offset="1" stop-color="#060403"/></linearGradient>
 <linearGradient id="desk" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2b130b"/><stop offset=".5" stop-color="#1c0c07"/><stop offset="1" stop-color="#0b0503"/></linearGradient>
 <radialGradient id="pool" cx="360" cy="700" r="380" gradientUnits="userSpaceOnUse" gradientTransform="translate(360 700) scale(1 .3) translate(-360 -700)"><stop offset="0" stop-color="#ffcf8a" stop-opacity=".55"/><stop offset=".45" stop-color="#d98a3c" stop-opacity=".2"/><stop offset="1" stop-color="#d98a3c" stop-opacity="0"/></radialGradient>
 <radialGradient id="spill" cx="330" cy="560" r="760" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#e0a060" stop-opacity=".22"/><stop offset=".55" stop-color="#a0602c" stop-opacity=".06"/><stop offset="1" stop-color="#000" stop-opacity="0"/></radialGradient>
 <radialGradient id="top" cx="800" cy="60" r="520" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#f0c27a" stop-opacity=".22"/><stop offset="1" stop-color="#000" stop-opacity="0"/></radialGradient>
 <linearGradient id="rim" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#f3c787"/><stop offset="1" stop-color="#f3c787" stop-opacity="0"/></linearGradient>
 <linearGradient id="chair" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2a0e09"/><stop offset=".6" stop-color="#170705"/><stop offset="1" stop-color="#0c0403"/></linearGradient>
 <linearGradient id="fur" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#a39d94"/><stop offset=".55" stop-color="#6e6961"/><stop offset="1" stop-color="#3a3632"/></linearGradient>
 <radialGradient id="furHead" cx=".4" cy=".55" r=".7"><stop offset="0" stop-color="#b4ada3"/><stop offset=".7" stop-color="#77716a"/><stop offset="1" stop-color="#45413c"/></radialGradient>
 <linearGradient id="skin" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#d4a27a"/><stop offset="1" stop-color="#7c5238"/></linearGradient>
 <linearGradient id="shade" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#0b2a1f"/><stop offset=".85" stop-color="#145a40"/><stop offset="1" stop-color="#9fe0b8"/></linearGradient>
 <linearGradient id="brass" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#5a3c14"/><stop offset=".4" stop-color="#e0b25a"/><stop offset="1" stop-color="#4a3010"/></linearGradient>
 <linearGradient id="door" x1="0" y1="1" x2="0" y2="0"><stop offset="0" stop-color="#e8d8b0" stop-opacity=".16"/><stop offset="1" stop-color="#e8d8b0" stop-opacity="0"/></linearGradient>
 <linearGradient id="whisky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#e59a3a"/><stop offset="1" stop-color="#6a2c0a"/></linearGradient>
 <radialGradient id="eyeGlow"><stop offset="0" stop-color="#ffd27a" stop-opacity=".9"/><stop offset="1" stop-color="#ffb030" stop-opacity="0"/></radialGradient>
 <filter id="b2"><feGaussianBlur stdDeviation="2"/></filter><filter id="b6"><feGaussianBlur stdDeviation="6"/></filter><filter id="b14"><feGaussianBlur stdDeviation="14"/></filter>
 <filter id="grain" x="0" y="0" width="100%" height="100%"><feTurbulence baseFrequency=".9" numOctaves="2" seed="4"/><feColorMatrix values="0 0 0 0 .5 0 0 0 0 .4 0 0 0 0 .3 0 0 0 .09 0"/></filter>
</defs>

<!-- wall: dark panelling -->
<rect width="1600" height="900" fill="url(#wall)"/>
<g stroke="#1a110b" stroke-width="2" fill="none" opacity=".8">
 <path d="M80 0V640M260 0V640M440 0V640M1160 0V640M1340 0V640M1520 0V640"/>
 <path d="M0 470H1600" stroke="#22160d"/><path d="M0 478H1600" stroke="#0a0604"/>
 <rect x="100" y="80" width="140" height="360"/><rect x="280" y="80" width="140" height="360"/><rect x="1180" y="80" width="140" height="360"/><rect x="1360" y="80" width="140" height="360"/>
</g>
<!-- moonlight through the blinds, on the right wall -->
<g class="blinds"><g class="beam" filter="url(#b6)">
 <g fill="#f2c98c" opacity=".16" transform="translate(1020 40) skewY(-12)">
  <rect y="0" width="560" height="22"/><rect y="40" width="560" height="22"/><rect y="80" width="560" height="22"/><rect y="120" width="560" height="22"/><rect y="160" width="560" height="22"/><rect y="200" width="560" height="22"/><rect y="240" width="560" height="22"/><rect y="280" width="560" height="22"/><rect y="320" width="560" height="22"/>
 </g></g>
 <rect x="1000" y="0" width="600" height="520" fill="url(#top)" opacity=".0"/>
</g>
<rect width="1600" height="900" fill="url(#spill)"/>
<rect width="1600" height="900" fill="url(#top)"/>

<!-- the chair -->
<path d="M560 650V330C560 300 585 290 612 292C617 196 650 118 800 108C950 118 983 196 988 292C1015 290 1040 300 1040 330V650Z" fill="url(#chair)"/>
<path d="M612 292C617 196 650 118 800 108C950 118 983 196 988 292" fill="none" stroke="url(#rim)" stroke-width="3" opacity=".55"/>
<path d="M560 330C560 300 585 290 612 292M988 292C1015 290 1040 300 1040 330" fill="none" stroke="#f3c787" stroke-width="2" opacity=".25"/>
<g fill="#000" opacity=".55"><circle cx="680" cy="190" r="3"/><circle cx="740" cy="160" r="3"/><circle cx="800" cy="150" r="3"/><circle cx="860" cy="160" r="3"/><circle cx="920" cy="190" r="3"/><circle cx="710" cy="230" r="3"/><circle cx="890" cy="230" r="3"/></g>

<!-- the man -->
<g class="chest">
 <path d="M600 650C600 470 612 402 652 374C692 347 736 332 772 318L800 346L828 318C864 332 908 347 948 374C988 402 1000 470 1000 650Z" fill="#090706"/>
 <path d="M652 374C692 347 736 332 772 318M828 318C864 332 908 347 948 374" fill="none" stroke="#f3c787" stroke-width="3" opacity=".42" filter="url(#b2)"/>
 <path d="M772 318L800 346L828 318L816 430L800 470L784 430Z" fill="#5a5247"/>
 <path d="M792 346H808L812 466L800 488L788 466Z" fill="#1f0d0b"/>
 <path d="M772 318L748 424L792 486M828 318L852 424L808 486" fill="none" stroke="#1c1714" stroke-width="3"/>
 <path d="M772 318L748 424" fill="none" stroke="#f3c787" stroke-width="1.2" opacity=".25"/>
 <circle cx="866" cy="372" r="7" fill="#6a1410"/><circle cx="866" cy="372" r="3" fill="#a3281f"/>
 <!-- neck + head, lit from above: forehead and hair catch the light, the eyes stay in shadow -->
 <path d="M774 292H826V336L800 346L774 336Z" fill="#2a1b14"/>
 <path d="M744 240C742 190 770 165 800 165C832 165 858 190 856 240C856 268 848 292 834 306C822 318 812 322 800 322C788 322 776 318 765 305C752 292 744 268 744 240Z" fill="#20150f"/>
 <path d="M742 236C736 238 735 258 744 268M858 236C864 238 865 258 856 268" fill="#1a110c" stroke="#3a2618" stroke-width="2"/>
 <ellipse cx="800" cy="212" rx="46" ry="24" fill="#c38a5a" opacity=".42" filter="url(#b6)"/>
 <rect x="752" y="228" width="96" height="30" rx="14" fill="#000" opacity=".78" filter="url(#b6)"/>
 <path d="M801 250L803 272" fill="none" stroke="#d9a070" stroke-width="2" opacity=".18"/>
 <ellipse cx="768" cy="290" rx="18" ry="16" fill="#6a4128" opacity=".22" filter="url(#b6)"/>
 <path d="M784 296Q800 300 816 295" fill="none" stroke="#0a0605" stroke-width="2.5"/>
 <path d="M746 232C744 185 772 163 800 163C830 163 858 186 855 232C846 205 826 194 800 194C774 194 754 206 746 232Z" fill="#14100d"/>
 <path d="M752 200C764 176 782 166 800 165C822 165 842 178 850 200" fill="none" stroke="#e7c48e" stroke-width="2.5" opacity=".5"/>
</g>

<!-- his left arm, the cat lying on it -->
<path d="M952 378C998 420 1012 520 1002 580C996 604 960 608 900 602L880 590C930 586 958 570 962 540C966 482 950 432 928 402Z" fill="#0b0908"/>
<g transform="translate(1782 0) scale(-1 1)"><g class="tail"><path d="M998 566C1036 586 1044 630 1026 668" fill="none" stroke="#5e5952" stroke-width="17" stroke-linecap="round"/><path d="M998 566C1036 586 1044 630 1026 668" fill="none" stroke="#2c2926" stroke-width="17" stroke-linecap="round" stroke-dasharray="7 12" opacity=".7"/></g>
<g class="cat">
 <path class="cat-body" d="M822 562C822 516 862 488 922 488C978 488 1014 516 1012 554C1010 590 966 604 912 602C862 600 822 592 822 562Z" fill="url(#fur)"/>
 <g fill="none" stroke="#2e2b27" stroke-width="6" stroke-linecap="round" opacity=".55"><path d="M880 494C872 520 874 548 884 572"/><path d="M915 490C906 520 908 552 918 580"/><path d="M950 494C944 520 946 552 954 578"/><path d="M982 506C978 528 980 552 986 568"/></g>
 <path d="M840 560C870 590 950 600 1000 576" fill="none" stroke="#ffd59a" stroke-width="2" opacity=".18"/>
 <g class="ear"><path d="M778 505L772 470L798 489Z" fill="#6c665f"/><path d="M780 500L777 480L792 491Z" fill="#3f2826"/></g>
 <path d="M822 488L843 468L844 504Z" fill="#6c665f"/><path d="M826 490L840 477L840 499Z" fill="#3f2826"/>
 <path d="M770 526C770 501 788 486 808 486C830 486 847 501 847 524C847 546 830 559 808 559C787 559 770 547 770 526Z" fill="url(#furHead)"/>
 <path d="M790 494L795 508M808 490V506M826 494L821 508" stroke="#2e2b27" stroke-width="3" stroke-linecap="round" opacity=".6"/>
 <ellipse cx="808" cy="540" rx="14" ry="10" fill="#c9c2b6" opacity=".55"/>
 <path d="M804 534H812L808 539Z" fill="#4a2a26"/>
 <g stroke="#e9e2d4" stroke-width=".9" opacity=".45"><path d="M796 540L760 534M796 543L762 546M820 540L856 534M820 543L854 547"/></g>
 <g class="blink"><g class="lids">
  <path d="M786 522Q794 514 802 522Q794 529 786 522Z" fill="#e3ad3e"/><path d="M814 522Q822 514 830 522Q822 529 814 522Z" fill="#e3ad3e"/>
  <rect class="pupil" x="793" y="516" width="2.2" height="12" rx="1.1" fill="#0b0705"/><rect class="pupil" x="821" y="516" width="2.2" height="12" rx="1.1" fill="#0b0705"/>
 </g></g>
</g></g>
<!-- his right arm, stroking -->
<path d="M612 420C600 480 604 560 642 604L692 592C672 542 668 470 680 410Z" fill="#0b0908"/>
<g class="hand">
 <path d="M630 614C700 592 790 554 846 528L832 482C772 506 700 540 630 560Z" fill="#0b0908"/>
 <path d="M630 560C700 540 772 506 832 482" fill="none" stroke="#f3c787" stroke-width="2" opacity=".3"/>
 <path d="M832 482L846 528L862 522L848 478Z" fill="#cbc1ae"/>
 <path d="M848 478C874 466 910 464 936 472C952 478 953 494 940 501C918 512 890 520 862 522Z" fill="url(#skin)"/>
 <path d="M884 472C902 470 920 472 934 477M872 498L930 493M874 508L926 503" fill="none" stroke="#5a3620" stroke-width="1.2" opacity=".6"/>
 <circle cx="930" cy="487" r="3.2" fill="#e8c06a"/><circle cx="929" cy="486" r="1.2" fill="#fff4d0"/>
</g>

<!-- the desk -->
<path d="M150 640H1450L1700 900H-100Z" fill="url(#desk)"/>
<path d="M150 640H1450" stroke="#e7b273" stroke-width="2" opacity=".35"/>
<path d="M150 644H1450" stroke="#000" stroke-width="3" opacity=".6"/>
<g stroke="#3a1a0e" stroke-width="1.2" opacity=".55" fill="none"><path d="M300 640L120 900M520 640L470 900M700 640L700 900M940 640L990 900M1180 640L1330 900M1380 640L1620 900"/></g>
<path d="M500 684H1100L1170 872H430Z" fill="#1a0d09"/>
<path d="M510 690H1090L1156 864H444Z" fill="none" stroke="#c8a064" stroke-width="1.2" opacity=".3"/>
<rect width="1600" height="900" fill="url(#pool)"/>
<!-- door light from behind you, with your shadow drawn on top of the files (see .fx below) -->
<path d="M520 900L1080 900L890 640H710Z" fill="url(#door)"/>

<!-- lamp -->
<ellipse cx="330" cy="654" rx="48" ry="11" fill="url(#brass)"/>
<rect x="326" y="566" width="8" height="88" fill="url(#brass)"/>
<path d="M246 566H414L392 516H268Z" fill="url(#shade)"/>
<path d="M268 516H392" stroke="#5fd39a" stroke-width="1" opacity=".4"/>
<path d="M248 566H412" stroke="#fff1cc" stroke-width="3" opacity=".9"/>
<ellipse cx="330" cy="570" rx="90" ry="12" fill="#ffe2a8" opacity=".45" filter="url(#b6)"/>
<!-- whisky + ashtray -->
<g><path d="M1110 610H1160L1155 668H1115Z" fill="#c9b18a" opacity=".16" stroke="#f0d9a8" stroke-opacity=".35"/><path d="M1113 636H1157L1155 666H1115Z" fill="url(#whisky)" opacity=".85"/><path d="M1118 616L1121 662" stroke="#fff5dc" stroke-width="2" opacity=".5"/><rect x="1128" y="630" width="14" height="12" fill="#fff" opacity=".22" transform="rotate(12 1135 636)"/></g>
<g transform="translate(-560 -34)"><ellipse cx="1262" cy="704" rx="56" ry="15" fill="#2a2320" stroke="#c9b18a" stroke-opacity=".3"/><ellipse cx="1262" cy="701" rx="38" ry="9" fill="#0e0b0a"/>
<path d="M1226 700L1300 684" stroke="#4a2a16" stroke-width="9" stroke-linecap="round"/><path d="M1226 700L1252 694" stroke="#c9a86a" stroke-width="9" opacity=".25"/>
<circle class="ember" cx="1303" cy="683" r="4" fill="#ff7a2a"/><circle class="ember" cx="1303" cy="683" r="12" fill="#ff7a2a" opacity=".35" filter="url(#b6)"/></g>

</svg>
<svg class="fx" viewBox="0 0 1600 900" preserveAspectRatio="none" aria-hidden="true">
 <g class="you" filter="url(#bY)"><filter id="bY"><feGaussianBlur stdDeviation="4"/></filter>
  <path d="M800 682C816 682 824 694 824 708C824 720 817 729 808 733C842 741 884 760 904 800L948 900H652L696 800C716 760 758 741 792 733C783 729 776 720 776 708C776 694 784 682 800 682Z" fill="#000" opacity=".62"/></g>
</svg>
<svg class="grain" viewBox="0 0 1600 900" preserveAspectRatio="none" aria-hidden="true"><filter id="grain" x="0" y="0" width="100%" height="100%"><feTurbulence baseFrequency=".9" numOctaves="2" seed="4"/><feColorMatrix values="0 0 0 0 .5 0 0 0 0 .4 0 0 0 0 .3 0 0 0 .09 0"/></filter><rect width="1600" height="900" filter="url(#grain)"/></svg>
<svg class="fx" id="darksvg" viewBox="0 0 1600 900" preserveAspectRatio="none" aria-hidden="true">
 <rect id="dark" width="1600" height="900" fill="#000"/>
 <g id="glare" transform="translate(1782 0) scale(-1 1)"><circle cx="794" cy="522" r="16" fill="url(#eyeGlow)"/><circle cx="822" cy="522" r="16" fill="url(#eyeGlow)"/>
  <path d="M786 522Q794 515 802 522Q794 528 786 522Z" fill="#ffc451"/><path d="M814 522Q822 515 830 522Q822 528 814 522Z" fill="#ffc451"/>
  <rect x="793" y="517" width="2" height="10" fill="#000"/><rect x="821" y="517" width="2" height="10" fill="#000"/></g>
</svg></div>''';
