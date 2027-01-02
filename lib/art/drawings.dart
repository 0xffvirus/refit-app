// The drawn objects and icons, as small SVG fragments. Objects stand on y 112 of
// a 120 box, icons sit in a 24 box. Classes name the colour: see `Drawing`.

const objects = <String, String>{
  'glass':
      '<path class="oP" opacity=".66" d="M30 20H90L83.5 103Q82.5 112 74 112H46Q37.5 112 36.5 103Z"/><path class="oB2" d="M35.55176 50.72H84.44824L79 99Q78.5 105 72.5 105H47.5Q41.5 105 41 99Z"/><path class="oB3" d="M72 50.72H84.44824L79 99Q78.5 105 72.5 105H62Q71 84 72 50.72Z"/><ellipse class="oBl" cx="60" cy="50.72" rx="24.44824" ry="5"/><path class="sP" d="M39.5 30L44 92" stroke-width="5" opacity="0.75"/>',
  'small':
      '<path class="oP" opacity=".72" d="M48.6 51H71.4V54C71.4 63 79 62 79 70V104Q79 112 71 112H49Q41 112 41 104V70C41 62 48.6 63 48.6 54Z"/><path class="oB2" d="M45.5 74H74.5V102Q74.5 107.5 69.5 107.5H50.5Q45.5 107.5 45.5 102Z"/><path class="oB3" d="M66.08 74H74.5V102Q74.5 107.5 69.5 107.5H60.760000000000005Q67.6 84 66.08 74Z"/><path class="oBl" d="M45.5 71H74.5V76H45.5Z"/><path class="sP" d="M50 72V94" stroke-width="4.5" opacity="0.75"/><rect class="oP" x="46.6" y="36" width="26.799999999999997" height="14" rx="4"/><path class="oP2" d="M66.4 36H69.4Q73.4 36 73.4 40V46Q73.4 50 69.4 50H66.4Z"/>',
  'big':
      '<path class="oP" opacity=".72" d="M45 21H75V24C75 33 85 32 85 40V104Q85 112 77 112H43Q35 112 35 104V40C35 32 45 33 45 24Z"/><path class="oB2" d="M39.5 44H80.5V102Q80.5 107.5 75.5 107.5H44.5Q39.5 107.5 39.5 102Z"/><path class="oB3" d="M68 44H80.5V102Q80.5 107.5 75.5 107.5H61Q70 84 68 44Z"/><path class="oBl" d="M39.5 41H80.5V46H39.5Z"/><path class="sP" d="M44 42V94" stroke-width="4.5" opacity="0.75"/><rect class="oP" x="43" y="6" width="34" height="14" rx="4"/><path class="oP2" d="M70 6H73Q77 6 77 10V16Q77 20 73 20H70Z"/>',
  'jug':
      '<path class="sP" d="M84 44Q112 42 108 68Q105 88 82 88" stroke-width="9" opacity=".8"/><path class="oP" opacity=".68" d="M22 16L34 24H84L92 92Q92 112 76 112H36Q20 112 21 92L30 30Z"/><path class="oB2" d="M28.5 50H84.5L87 93Q87 106 75 106H37Q26 106 26 93Z"/><path class="oB3" d="M70 50H84.5L87 93Q87 106 75 106H60Q74 86 70 50Z"/><ellipse class="oBl" cx="56.5" cy="50" rx="28" ry="5"/><path class="sP" d="M37 34L33 92" stroke-width="5" opacity="0.75"/>',
  'cup':
      '<path class="sR2" d="M82 56H92Q106 58 103 74Q100 88 80 90" stroke-width="9"/><path class="oR" d="M18 46H86V82Q86 112 60 112H44Q18 112 18 82Z"/><path class="oR2" d="M68 46H86V82Q86 112 60 112H50Q70 102 68 46Z"/><ellipse class="oP" cx="52" cy="46" rx="34" ry="8"/><ellipse class="oO3" cx="52" cy="47" rx="28" ry="5.5"/><path class="sP" d="M28 62V84" stroke-width="4.5" opacity="0.75"/><path class="sP kd" d="M42 30Q36 22 42 14M60 30Q54 20 60 10" stroke-width="4.5" opacity=".8"/>',
  'kabsa':
      '<ellipse class="oP2" cx="60" cy="101" rx="54" ry="11"/><ellipse class="oP" cx="60" cy="97" rx="54" ry="11.5"/><ellipse class="oP2" cx="60" cy="97" rx="43" ry="7.5"/><path class="oC" d="M15 95C18 64 36 46 60 46C85 46 102 64 105 95Q60 108 15 95Z"/><path class="oC2" d="M80 51C95 59 104 75 105 95Q92 99 74 101Q92 76 80 51Z"/><path class="oO2" d="M42 62C32 42 46 24 64 30C82 35 84 54 71 64C60 72 48 73 42 62Z"/><path class="oO3" d="M70 33C84 41 82 56 71 64C64 69 56 71 50 69C68 64 78 50 70 33Z"/><path class="sP" d="M72 34L88 17" stroke-width="8.5"/><circle class="oP" cx="89" cy="11" r="6"/><circle class="oP" cx="95" cy="18" r="6"/><path class="sOl" d="M47 52Q48 42 58 39" stroke-width="5"/><g class="kd"><g class="oK"><ellipse cx="32" cy="82" rx="4" ry="3"/><ellipse cx="52" cy="88" rx="4" ry="3"/><ellipse cx="86" cy="84" rx="4" ry="3"/></g><g class="oP"><ellipse cx="42" cy="78" rx="5.5" ry="2.6" transform="rotate(-24 42 78)"/><ellipse cx="70" cy="82" rx="5.5" ry="2.6" transform="rotate(20 70 82)"/><ellipse cx="94" cy="76" rx="4.5" ry="2.4" transform="rotate(50 94 76)"/></g></g>',
  'ful':
      '<circle class="oOl" cx="82" cy="43" r="31"/><path class="oO" d="M82 12A31 31 0 0 1 92 72Q108 42 82 12Z"/><g class="oO kd"><circle cx="72" cy="34" r="3.5"/><circle cx="84" cy="24" r="3"/><circle cx="66" cy="46" r="2.6"/></g><ellipse class="oP" cx="60" cy="66" rx="46" ry="11"/><ellipse class="oO3" cx="60" cy="67" rx="41" ry="8.5"/><path class="sY kd" d="M34 67Q44 62 52 67T72 66" stroke-width="4.5"/><g class="oK kd"><ellipse cx="42" cy="71" rx="5" ry="2.8"/><ellipse cx="80" cy="69" rx="5" ry="2.8"/><ellipse cx="62" cy="72" rx="5" ry="2.8"/></g><path class="oP" d="M14 66H106C106 92 92 108 78 110H42C28 108 14 92 14 66Z"/><path class="oP2" d="M84 66H106C106 92 92 108 78 110H58C76 104 86 88 84 66Z"/><path class="sP" d="M23 76Q26 90 36 98" stroke-width="4.5" opacity=".5"/>',
  'yoghurt':
      '<ellipse class="oBl" cx="60" cy="66" rx="46" ry="11"/><path class="oP" d="M20 66C24 48 42 56 48 44C53 33 70 33 72 46C75 56 96 50 100 66Q60 80 20 66Z"/><path class="oP2" d="M72 46C75 56 96 50 100 66Q86 71 70 72Q80 60 72 46Z"/><path class="sY" d="M36 62Q48 50 58 59T84 59" stroke-width="5.5"/><path class="oB" d="M14 66H106C106 92 92 108 78 110H42C28 108 14 92 14 66Z"/><path class="oB2" d="M84 66H106C106 92 92 108 78 110H58C76 104 86 88 84 66Z"/><path class="sP" d="M23 76Q26 90 36 98" stroke-width="4.5" opacity=".5"/>',
  'dates':
      '<ellipse class="oP2" cx="60" cy="101" rx="50" ry="11"/><ellipse class="oP" cx="60" cy="97" rx="50" ry="11.5"/><ellipse class="oP2" cx="60" cy="97" rx="39" ry="7.5"/><g class="oO3"><rect x="17" y="74" width="44" height="23" rx="11.5" transform="rotate(-8 39 85)"/><rect x="60" y="74" width="44" height="23" rx="11.5" transform="rotate(10 82 85)"/></g><path class="oK" d="M40 97Q60 90 58 78Q63 86 56 94Q50 98 40 97ZM84 99Q103 98 102 86Q108 94 102 99Q94 103 84 99Z" opacity=".55"/><rect class="oO3" x="37" y="56" width="46" height="24" rx="12" transform="rotate(-5 60 68)"/><path class="oK" d="M62 80Q82 78 81 63Q88 72 81 77Q74 82 62 80Z" opacity=".55"/><path class="sO" d="M46 65Q56 60 68 61M27 84Q34 79 44 79M70 81Q80 80 90 84" stroke-width="4"/>',
  'eggs':
      '<ellipse class="oP2" cx="60" cy="101" rx="54" ry="11"/><ellipse class="oP" cx="60" cy="97" rx="54" ry="11.5"/><ellipse class="oP2" cx="60" cy="97" rx="43" ry="7.5"/><path class="oP" d="M12 92C10 78 28 80 38 76C50 70 56 82 68 76C84 68 110 78 108 92C106 105 76 104 60 103C38 106 14 105 12 92Z"/><path class="oP2" d="M12 92C14 105 38 106 60 103C76 104 106 105 108 92C108 98 100 99 84 98C66 97 46 101 28 98C18 97 12 97 12 92Z"/><path class="oY" d="M24 88A15 12 0 0 1 54 88Q54 95 39 95T24 88Z"/><path class="oY" d="M66 88A15 12 0 0 1 96 88Q96 95 81 95T66 88Z"/><path class="oY2" d="M46 79A15 12 0 0 1 54 88Q54 95 39 95Q50 90 46 79ZM88 79A15 12 0 0 1 96 88Q96 95 81 95Q92 90 88 79Z"/><path class="sP" d="M31 85Q33 81 38 80.5M73 85Q75 81 80 80.5" stroke-width="3.5" opacity="0.9"/>',
  'shawarma':
      '<ellipse class="oP2" cx="60" cy="101" rx="54" ry="11"/><ellipse class="oP" cx="60" cy="97" rx="54" ry="11.5"/><ellipse class="oP2" cx="60" cy="97" rx="43" ry="7.5"/><g transform="rotate(20 60 64)"><path class="oG3" d="M40 22Q38 8 50 12Q54 2 62 10Q72 2 76 14Q84 14 80 26Z"/><path class="oO3" d="M44 24Q46 10 56 16Q64 8 70 18Q78 18 77 28Z"/><path class="oOl" d="M41 24Q60 34 79 24V88Q79 101 60 101Q41 101 41 88Z"/><path class="oO" d="M68 28.5Q74 27 79 24V88Q79 101 60 101Q72 80 68 28.5Z"/><path class="oP" d="M41 56L79 44V88Q79 101 60 101Q41 101 41 88Z"/><path class="oP2" d="M67 48L79 44V88Q79 101 60 101Q70 84 67 48Z"/><path class="sO2 kd" d="M48 64V86M56 62V90" stroke-width="3.5"/></g>',
  'laban':
      '<path class="oP" d="M26 44L40 20H80L94 44V106Q94 112 88 112H32Q26 112 26 106Z"/><path class="oP2" d="M72 44L80 20L94 44V106Q94 112 88 112H72Z"/><path class="oB" d="M26 66H72V96H26Z"/><path class="oB2" d="M72 66H94V96H72Z"/><rect class="oP2" x="38" y="8" width="44" height="14" rx="3"/><path class="sP2 kd" d="M26 44H72L80 21" stroke-width="2.5"/><path class="oP" d="M49 70C55 78 58 81 58 86A9 9 0 0 1 40 86C40 81 43 78 49 70Z"/>',
  'tin':
      '<path class="oO" d="M24 26H96V102Q96 112 60 112T24 102Z"/><path class="oO2" d="M78 26H96V102Q96 110 70 111.5Q80 96 78 26Z"/><ellipse class="oS2" cx="60" cy="26" rx="36" ry="10"/><ellipse class="oS" cx="60" cy="24" rx="36" ry="10"/><ellipse class="oS2" cx="60" cy="24" rx="27" ry="6"/><rect class="oP" x="32" y="52" width="46" height="36" rx="4"/><path class="oK" d="M38 58H41V82H38ZM44 58H50V82H44ZM53 58H55.5V82H53ZM58 58H63V82H58ZM66 58H68V82H66ZM70 58H73V82H70Z"/>',
  'book':
      '<path class="oR" d="M24 18Q24 8 34 8H92V112H34Q24 112 24 102Z"/><path class="oP" d="M30 101Q30 94 38 94H92V106H38Q30 106 30 101Z"/><path class="oP2" d="M30 101Q30 106 38 106H92V101Z"/><path class="oR2" d="M24 18Q24 8 34 8H38V94Q24 94 24 102Z"/><path class="oG" d="M68 8H82V44L75 36L68 44Z"/><path class="sP" d="M48 24H58M48 36H58" stroke-width="5" opacity="0.75"/>',
  'bookOpen':
      '<path class="oR2" d="M4 50Q32 40 60 54Q88 40 116 50V102Q88 92 60 106Q32 92 4 102Z"/><path class="oP" d="M10 44Q36 34 60 50V98Q36 84 10 94Z"/><path class="oP2" d="M110 44Q84 34 60 50V98Q84 84 110 94Z"/><path class="sC2 kd" d="M20 54Q36 49 50 57M20 66Q36 61 50 69M20 78Q36 73 50 81" stroke-width="3.6"/><path class="sC3 kd" d="M100 54Q84 49 70 57M100 66Q84 61 70 69M100 78Q88 74 82 75" stroke-width="3.6"/>',
  'shoes':
      '<g transform="translate(24 -8)"><path class="oO2" d="M8 66Q18 72 32 62Q40 78 62 82Q92 84 92 102H8Q3 82 8 66Z"/><path class="oO3" d="M62 82Q92 84 92 102H56Q72 98 62 82Z"/><path class="oP2" d="M5 99H94Q96 112 86 112H13Q5 112 5 99Z"/><path class="sP kd" d="M44 72L36 82M54 77L46 87" stroke-width="5"/></g><path class="oO" d="M8 66Q18 72 32 62Q40 78 62 82Q92 84 92 102H8Q3 82 8 66Z"/><path class="oO2" d="M62 82Q92 84 92 102H56Q72 98 62 82Z"/><path class="oP" d="M5 99H94Q96 112 86 112H13Q5 112 5 99Z"/><path class="sP kd" d="M44 72L36 82M54 77L46 87" stroke-width="5"/>',
  'dumbbell':
      '<rect class="oS" x="34" y="70" width="52" height="14" rx="4"/><rect class="oS2" x="34" y="78" width="52" height="6" rx="3"/><g class="oK"><rect x="4" y="62" width="11" height="30" rx="5"/><rect x="105" y="62" width="11" height="30" rx="5"/></g><rect class="oR" x="12" y="42" width="26" height="70" rx="10"/><path class="oR2" d="M28 42Q38 42 38 52V102Q38 112 28 112Z"/><rect class="oR" x="82" y="42" width="26" height="70" rx="10"/><path class="oR2" d="M98 42Q108 42 108 52V102Q108 112 98 112Z"/><path class="sP" d="M19 54V88M89 54V88" stroke-width="4" opacity="0.6"/>',
  'plates':
      '<ellipse class="oK" cx="66" cy="62" rx="44" ry="50"/><ellipse class="oB3" cx="60" cy="62" rx="44" ry="50"/><ellipse class="oB" cx="54" cy="62" rx="44" ry="50"/><ellipse class="oB2" cx="54" cy="62" rx="30" ry="35"/><ellipse class="oB" cx="54" cy="62" rx="16" ry="19"/><ellipse class="oS" cx="54" cy="62" rx="7.5" ry="9"/><path class="sP" d="M20 46Q26 28 40 20" stroke-width="5" opacity="0.6"/>',
  'stand':
      '<path class="oK" opacity=".16" d="M16 106H108L102 112H22Z"/><path class="sW2" d="M84 66L34 108" stroke-width="10"/><path class="sW" d="M36 66L86 108" stroke-width="10"/><path class="oW" d="M18 62L60 78L102 62V70L60 87L18 70Z"/><path class="oG3" d="M12 46Q40 42 60 62Q80 42 108 46V62Q80 60 60 77Q40 60 12 62Z"/><path class="oP" d="M17 40Q42 38 60 58V69Q42 50 17 52Z"/><path class="oP2" d="M103 40Q78 38 60 58V69Q78 50 103 52Z"/>',
  'lamp':
      '<rect class="oS2" x="56" y="54" width="8" height="52"/><path class="oS" d="M38 106Q38 102 44 102H76Q82 102 82 106V112H38Z"/><path class="oY" d="M42 12H78L96 58H24Z"/><path class="oY2" d="M66 12H78L96 58H72Z"/><path class="sP" d="M46 22L38 46" stroke-width="5" opacity="0.7"/>',
  'bed':
      '<path class="oW" d="M4 30Q4 24 10 24T16 30V112H4Z"/><path class="oW2" d="M108 62Q108 56 113 56T118 62V112H108Z"/><path class="oW2" d="M10 88H112V100H10Z"/><path class="oP2" d="M14 74H110V90H14Z"/><path class="oP" d="M18 60Q18 50 30 50H44Q54 50 54 62V76H18Z"/><path class="oB" d="M42 76Q42 58 62 58H94Q111 58 111 74V92H42Z"/><path class="oB2" d="M42 82H111V92H42Z"/><path class="oBl" d="M42 76Q42 58 62 58H66Q54 62 54 82H42Z"/>',
  'moon':
      '<path class="oY" d="M74 12A48 48 0 1 0 106 78A40 40 0 0 1 74 12Z"/><path class="oY2" d="M106 78A48 48 0 0 1 30 92A50 50 0 0 0 106 78Z"/><g class="oY2 kd"><circle cx="42" cy="58" r="6"/><circle cx="58" cy="84" r="4"/><circle cx="52" cy="38" r="3.5"/></g>',
  'sun':
      '<circle class="oY" cx="60" cy="62" r="28"/><path class="oY2" d="M76 39A28 28 0 0 1 44 85A32 32 0 0 0 76 39Z"/><path class="sY" d="M60 12V22M60 102V112M10 62H20M100 62H110M24.6 26.6L31.7 33.7M88.3 90.3L95.4 97.4M24.6 97.4L31.7 90.3M88.3 33.7L95.4 26.6" stroke-width="8"/>',
  'lantern':
      '<path class="sW2" d="M60 14V4" stroke-width="5"/><path class="oW" d="M60 10L88 36H32Z"/><path class="oW2" d="M60 10L88 36H66Z"/><path class="oY k-lit" d="M36 36H84L90 92H30Z"/><path class="oY2 k-lit2" d="M70 36H84L90 92H72Z"/><path class="oP k-lit" d="M60 54C67 64 69 68 69 74A9 9 0 0 1 51 74C51 68 53 64 60 54Z"/><path class="sW" d="M48 36L45 92M72 36L75 92" stroke-width="4.5"/><path class="oW" d="M26 92H94V102H26Z"/><path class="oW2" d="M34 102H86L82 112H38Z"/>',
  'toothbrush':
      '<g transform="rotate(38 60 60)"><rect class="oB" x="53" y="6" width="14" height="112" rx="7"/><path class="oB2" d="M62 6Q67 8 67 14V111Q67 117 60 118Q62 60 62 6Z"/><path class="oP" d="M67 12H86V44H67Z"/><path class="sP2 kd" d="M70 18H84M70 25H84M70 32H84M70 39H84" stroke-width="2.6"/></g><path class="oG" d="M82 20Q92 6 104 16Q114 26 102 36Q92 36 82 20Z"/>',
  'phone':
      '<rect class="oK" x="30" y="6" width="60" height="106" rx="14"/><rect class="oB" x="36" y="12" width="48" height="94" rx="9"/><path class="oB2" d="M36 74Q52 64 64 72T84 68V97Q84 106 75 106H45Q36 106 36 97Z"/><rect class="oK" x="52" y="16" width="16" height="5" rx="2.5"/><circle class="oG" cx="60" cy="48" r="9"/>',
  'pills':
      '<rect class="oP2" x="8" y="58" width="104" height="54" rx="10"/><rect class="oP" x="8" y="50" width="104" height="52" rx="10"/><path class="sP2" d="M34 50V102M60 50V102M86 50V102" stroke-width="3.5"/><rect class="oG" x="38" y="56" width="18" height="40" rx="5"/><g class="oR"><circle cx="21" cy="70" r="7"/><circle cx="21" cy="86" r="7"/></g><g class="oB"><circle cx="73" cy="78" r="8"/></g><g class="oO"><circle cx="99" cy="70" r="7"/><circle cx="99" cy="86" r="7"/></g><g transform="rotate(-32 76 30)"><rect class="oP" x="50" y="18" width="52" height="24" rx="12"/><path class="oR2" d="M76 18H90A12 12 0 0 1 90 42H76Z"/></g>',
  'plant':
      '<path class="sG3" d="M60 84V40M60 66Q48 60 38 46M60 72Q74 66 84 50" stroke-width="5.5"/><path class="oG2" d="M60 50C42 40 44 16 60 4C76 16 78 40 60 50Z"/><path class="oG3" d="M60 50C78 40 76 16 60 4Q66 30 60 50Z"/><path class="oG2" d="M44 60C26 62 12 48 12 30C30 28 46 42 44 60Z"/><path class="oG2" d="M78 64C94 64 110 52 110 36C92 34 76 46 78 64Z"/><path class="oG3" d="M78 64C94 64 110 52 110 36Q96 52 78 64Z"/><path class="oO" d="M30 78H90L84 105Q82 112 75 112H45Q38 112 36 105Z"/><path class="oO2" d="M72 78H90L84 105Q82 112 75 112H62Q72 100 72 78Z"/><rect class="oO" x="26" y="74" width="68" height="12" rx="5"/><path class="oO2" d="M74 74H89Q94 74 94 79V81Q94 86 89 86H74Z"/>',
  'pen':
      '<g transform="rotate(40 60 60)"><path class="oO" d="M50 10H70V88H50Z"/><path class="oO2" d="M63 10H70V88H63Z"/><path class="oR" d="M50 10Q50 2 60 2T70 10V16H50Z"/><path class="oS" d="M50 16H70V24H50Z"/><path class="oOl" d="M50 88H70L60 114Z"/><path class="oK" d="M56.5 105H63.5L60 114Z"/></g>',
  'coinjar':
      '<path class="oP" opacity=".62" d="M26 40Q22 46 22 54V98Q22 112 36 112H84Q98 112 98 98V54Q98 46 94 40Z"/><path class="oY" d="M28 74Q60 64 92 74V97Q92 106 83 106H37Q28 106 28 97Z"/><path class="oY2" d="M74 69Q84 70 92 74V97Q92 106 83 106H62Q78 92 74 69Z"/><path class="sY2 kd" d="M36 84H50M42 95H56M58 82H70" stroke-width="4"/><rect class="oW" x="24" y="26" width="72" height="15" rx="6"/><path class="oW2" d="M76 26H90Q96 26 96 32V35Q96 41 90 41H76Z"/><circle class="oY" cx="62" cy="12" r="11"/><path class="oY2" d="M68 3A11 11 0 0 1 54 20A14 14 0 0 0 68 3Z"/><path class="sP" d="M31 56V92" stroke-width="4.5" opacity="0.75"/>',
  'mat':
      '<path class="oR3" d="M16 26Q16 16 26 16H104V104H26Q16 104 16 94Z"/><path class="oR" d="M28 28H92V92H28Z"/><path class="oR3" d="M38 92V56Q40 42 60 34Q80 42 82 56V92Z"/><path class="oY kd" d="M33 33H87V36H33Z"/><path class="sP" d="M108 18V102" stroke-width="5" stroke-dasharray="1 9"/><path class="oR2" d="M10 94Q10 84 21 84H92V104H21Q10 104 10 94Z"/><circle class="oR3" cx="21" cy="94" r="5"/>',
  'bicycle':
      '<g class="sK" stroke-width="6.5"><circle cx="28" cy="86" r="23"/><circle cx="92" cy="86" r="23"/></g><path class="sO" d="M28 86L44 50H82L56 86ZM44 50L56 86M82 50L92 86M82 50L78 34H92" stroke-width="7" stroke-linejoin="round"/><path class="sK" d="M34 48H54" stroke-width="8.5"/><path class="sK" d="M88 33H98" stroke-width="7"/><circle class="oG" cx="56" cy="86" r="7"/>',
  'mosque':
      '<path class="sY" d="M58 12V4" stroke-width="4"/><path class="oG2" d="M22 62C22 38 42 30 58 12C74 30 94 38 94 62Z"/><path class="oG3" d="M58 12C74 30 94 38 94 62H72Q78 36 58 12Z"/><path class="oP" d="M12 62H100V112H12Z"/><path class="oP2" d="M72 62H100V112H72Z"/><path class="oP" d="M100 34H114V112H100Z"/><path class="oP2" d="M108 34H114V112H108Z"/><path class="oG2" d="M98 34Q100 22 107 16Q114 22 116 34Z"/><path class="oG3" d="M42 112V90Q44 80 54 74Q64 80 66 90V112Z"/><path class="oC2 kd" d="M20 88V80Q21 75 26 73Q31 75 32 80V88ZM78 88V80Q79 75 84 73Q89 75 90 80V88Z"/>',
  'camera':
      '<path class="oK" d="M36 34L44 22H76L84 34Z"/><rect class="oC" x="6" y="32" width="108" height="76" rx="14"/><path class="oC2" d="M88 32H100Q114 32 114 46V94Q114 108 100 108H76Q94 92 88 32Z"/><path class="oK" d="M6 56H114V66H6Z" opacity=".9"/><circle class="oP" cx="60" cy="70" r="31"/><circle class="oK" cx="60" cy="70" r="25"/><circle class="oB2" cx="60" cy="70" r="16"/><path class="sP" d="M51 66Q53 59 60 58" stroke-width="4.5" opacity="0.9"/><rect class="oO" x="90" y="40" width="14" height="9" rx="4"/>',
  'letter':
      '<rect class="oP" x="6" y="30" width="108" height="78" rx="9"/><path class="oP2" d="M6 100L48 66H72L114 100Q113 108 105 108H15Q7 108 6 100Z"/><path class="oC" d="M8 34Q10 30 15 30H105Q110 30 112 34L66 74Q60 79 54 74Z"/><path class="sC2" d="M8 35L54 74.5Q60 79 66 74.5L112 35" stroke-width="3.5"/><circle class="oR2" cx="60" cy="77" r="12"/><circle class="oR" cx="59" cy="75.5" r="8"/>',
  'key':
      '<g transform="rotate(-38 60 60)"><path class="oY" d="M50 52H114V68H108V82H98V68H90V78H80V68H50Z"/><path class="oY2" d="M50 62H114V68H108V82H98V68H90V78H80V68H50Z"/><path class="oY" fill-rule="evenodd" d="M30 32A28 28 0 1 0 30 88A28 28 0 1 0 30 32ZM28 50A10 10 0 1 1 28 70A10 10 0 1 1 28 50Z"/></g>',
  'mask':
      '<g transform="translate(60 62)"><path class="oR" d="M-50-20Q0-34 50-20Q58 4 44 20Q26 30 8 14Q0 8-8 14Q-26 30-44 20Q-58 4-50-20Z"/><path class="sR3" d="M-36 2Q-25 13-14 2M14 2Q25 13 36 2" stroke-width="4.5"/></g>',
  'lock':
      '<path class="sS" d="M36 56V38A24 24 0 0 1 84 38V56" stroke-width="12"/><path class="sS2" d="M84 42V56" stroke-width="12"/><rect class="oO" x="18" y="52" width="84" height="60" rx="14"/><path class="oO2" d="M78 52H88Q102 52 102 66V98Q102 112 88 112H66Q84 96 78 52Z"/><path class="oK" d="M60 68A9 9 0 0 1 64.5 84.5L67 98H53L55.5 84.5A9 9 0 0 1 60 68Z"/>',
  'scales':
      '<path class="oP2" d="M12 92Q12 84 20 84H100Q108 84 108 92V104Q108 112 100 112H20Q12 112 12 104Z"/><path class="oP" d="M22 58H98L110 92Q110 100 102 100H18Q10 100 10 92Z"/><path class="oB3" d="M38 64H82L85 82H35Z"/><path class="sP" d="M60 80L67 69" stroke-width="4"/><path class="sBl kd" d="M44 78L45 74M52 72L53 70M76 78L75 74" stroke-width="3"/>',
  'tape':
      '<path class="oY" d="M58 92H116V110H58Z"/><path class="sK" d="M68 110V102M78 110V99M88 110V102M98 110V99M108 110V102" stroke-width="3"/><path class="oR" d="M10 58A46 46 0 0 1 102 58V98Q102 112 88 112H24Q10 112 10 98Z"/><path class="oR2" d="M82 22A46 46 0 0 1 102 58V98Q102 112 88 112H70Q96 90 82 22Z"/><circle class="oP" cx="54" cy="62" r="27"/><circle class="oR2" cx="54" cy="62" r="13"/><path class="sP" d="M22 54Q24 38 36 29" stroke-width="5" opacity="0.6"/><path class="oY" d="M58 96H102V110H58Z"/><path class="sK" d="M68 110V102M78 110V99M88 110V102M98 110V99" stroke-width="3"/>',
  'whistle':
      '<path class="sK" d="M28 36Q30 8 58 12T96 28" stroke-width="5"/><path class="oO" d="M8 44Q8 38 14 38H108Q114 38 114 44V58Q114 64 108 64H84A36 36 0 1 1 20 58H14Q8 58 8 52Z"/><path class="oO2" d="M84 64A36 36 0 0 1 32 106Q76 104 74 64Z"/><circle class="oO2" cx="50" cy="78" r="21"/><path class="sP" d="M38 76A13 13 0 0 1 50 65" stroke-width="4" opacity=".55"/><path class="oK" d="M66 38H82V50H66Z"/><path class="sP" d="M18 46H52" stroke-width="4.5" opacity="0.6"/>',
  'clipboard':
      '<rect class="oW" x="18" y="14" width="84" height="98" rx="10"/><path class="oW2" d="M88 14H92Q102 14 102 24V102Q102 112 92 112H82Q90 100 88 14Z"/><rect class="oP" x="26" y="26" width="66" height="78" rx="4"/><path class="oS" d="M42 20Q42 14 48 14H50Q52 4 60 4T70 14H72Q78 14 78 20V30H42Z"/><path class="sG2" d="M34 48L39 53L47 43M34 68L39 73L47 63M34 88L39 93L47 83" stroke-width="4.5"/><path class="sC2" d="M56 48H82M56 68H82M56 88H74" stroke-width="4.5"/>',
  'pot':
      '<path class="sP kd" d="M44 20Q37 12 44 4M62 20Q55 10 62 2M80 20Q73 12 80 4" stroke-width="4.5" opacity=".8"/><path class="sO2" d="M14 66H2M106 66H118" stroke-width="10"/><path class="oO" d="M12 52H108V90Q108 112 86 112H34Q12 112 12 90Z"/><path class="oO2" d="M84 52H108V90Q108 112 86 112H62Q88 100 84 52Z"/><path class="oO3" d="M8 46Q8 42 14 42H106Q112 42 112 46T106 54H14Q8 54 8 46Z"/><path class="oOl" d="M20 42Q26 27 60 27T100 42Z"/><path class="oO" d="M74 28Q96 31 100 42H78Z"/><rect class="oK" x="50" y="20" width="20" height="9" rx="4.5"/><path class="sP" d="M24 64V88" stroke-width="5" opacity="0.6"/>',
  'recipe':
      '<path class="oC2" d="M22 18L104 10L112 100L30 110Z"/><rect class="oP" x="10" y="14" width="88" height="98" rx="9"/><path class="oO" d="M10 23Q10 14 19 14H89Q98 14 98 23V60H10Z"/><ellipse class="oP" cx="54" cy="50" rx="32" ry="7"/><path class="oC" d="M30 48C32 34 42 27 54 27S76 34 78 48Q54 55 30 48Z"/><path class="oO3" d="M48 34Q48 24 58 26T62 38Q52 42 48 34Z"/><path class="sP2" d="M22 74H78M22 86H86M22 98H60" stroke-width="5.5"/>',
  'qr':
      '<rect class="oP" x="8" y="8" width="104" height="104" rx="16"/><g class="oK"><path fill-rule="evenodd" d="M20 20H50V50H20ZM27 27V43H43V27ZM70 20H100V50H70ZM77 27V43H93V27ZM20 70H50V100H20ZM27 77V93H43V77Z"/><path d="M32 32H38V38H32ZM82 32H88V38H82ZM32 82H38V88H32ZM57 20H63V32H57ZM57 38H63V56H57ZM20 57H38V63H20ZM44 57H50V63H44ZM70 57H76V69H70ZM82 57H100V63H82ZM57 63H63V75H57ZM76 75H88V81H76ZM94 69H100V87H94ZM57 82H69V88H57ZM63 94H75V100H63ZM82 88H88V100H82ZM94 94H100V100H94Z"/></g>',
  'pad':
      '<rect class="oP" x="14" y="20" width="92" height="84" rx="7"/><path class="oP2" d="M84 20H99Q106 20 106 27V97Q106 104 99 104H76Q88 90 84 20Z"/><path class="sC2" d="M30 46H78M30 60H84M30 74H62" stroke-width="5"/><path class="oR" d="M14 27Q14 20 21 20H99Q106 20 106 27V32H14Z"/>',
  'steps':
      '<g class="oK"><path d="M24 64C14 58 16 24 32 22C48 22 48 46 44 62Z"/><path d="M26 72L43 69C46 84 40 92 34 92S26 84 26 72Z"/></g><g class="oK" transform="translate(44 18)"><path d="M24 64C14 58 16 24 32 22C48 22 48 46 44 62Z"/><path d="M26 72L43 69C46 84 40 92 34 92S26 84 26 72Z"/></g>',
  'shakshuka':
      '<path class="sK" d="M100 84L117 78" stroke-width="9"/><path class="oK" d="M4 76H108Q106 108 84 111H28Q6 108 4 76Z"/><ellipse class="oK" cx="56" cy="77" rx="52" ry="15"/><ellipse class="oO2" cx="56" cy="76" rx="46" ry="11.500"/><path class="oO3" d="M84 67.500Q102 71 102 76Q101 86 66 87.300Q92 80 84 67.500Z"/><path class="oP" d="M15 75C15 68 24 69 29 66C37 63 41 70 48 70C54 73 50 81 38 82C26 83 15 81 15 75Z"/><path class="oP" d="M55 74C56 67 64 69 70 66C79 65 82 70 90 71C96 76 88 83 76 83C64 83 54 81 55 74Z"/><path class="oY" d="M22 74A11 11 0 0 1 44 74Q44 79 33 79T22 74Z"/><path class="oY2" d="M39 66A11 11 0 0 1 44 74Q44 79 33 79Q42 75 39 66Z"/><path class="oY" d="M62 75A11 11 0 0 1 84 75Q84 80 73 80T62 75Z"/><path class="oY2" d="M79 67A11 11 0 0 1 84 75Q84 80 73 80Q82 76 79 67Z"/><g class="oG2 kd"><path d="M50 64Q55 60 58 65Q54 69 50 64ZM92 76Q97 73 99 77Q95 80 92 76ZM46 84Q51 81 53 85Q49 88 46 84Z"/></g><path class="sP" d="M14 92Q17 102 28 104" stroke-width="4.5" opacity="0.25"/>',
  'soup':
      '<path class="sP kd" d="M46 40Q38 31 46 22M66 40Q58 31 66 22" stroke-width="4.5" opacity=".8"/><path class="oY" d="M82 62A17 17 0 0 1 108 44Q108 60 96 68Z"/><path class="oP" d="M86 61A13 13 0 0 1 104 48Q103 58 94 64Z"/><ellipse class="oP" cx="60" cy="66" rx="46" ry="12"/><ellipse class="oY2" cx="60" cy="67" rx="41" ry="9"/><path class="sP" d="M36 67Q46 61 56 67T78 66" stroke-width="4"/><g class="oG2 kd"><ellipse cx="44" cy="72" rx="4" ry="2"/><ellipse cx="84" cy="70" rx="4" ry="2"/><ellipse cx="64" cy="73" rx="3.500" ry="1.800"/></g><path class="oR" d="M14 66H106C106 92 92 108 78 110H42C28 108 14 92 14 66Z"/><path class="oR2" d="M84 66H106C106 92 92 108 78 110H58C76 104 86 88 84 66Z"/><path class="sP" d="M23 76Q26 90 36 98" stroke-width="4.5" opacity="0.5"/>',
  'jareesh':
      '<ellipse class="oW2" cx="60" cy="66" rx="46" ry="12"/><path class="oC" d="M18 66C22 48 40 44 58 42C80 42 98 50 102 66Q60 82 18 66Z"/><path class="oC2" d="M78 45C92 49 100 56 102 66Q86 72 68 73.500Q86 62 78 45Z"/><path class="oO3" d="M38 54C42 42 54 36 64 38C78 38 84 48 82 56Q60 66 38 54Z"/><path class="sO2" d="M46 53Q54 43 62 50T77 51M50 47Q58 40 68 45" stroke-width="3.600"/><path class="oW" d="M14 66H106C106 92 92 108 78 110H42C28 108 14 92 14 66Z"/><path class="oW2" d="M84 66H106C106 92 92 108 78 110H58C76 104 86 88 84 66Z"/><path class="sP" d="M23 76Q26 90 36 98" stroke-width="4.5" opacity="0.5"/>',
  'samboosa':
      '<ellipse class="oP2" cx="60" cy="101" rx="58" ry="11"/><ellipse class="oP" cx="60" cy="97" rx="58" ry="11.5"/><ellipse class="oP2" cx="60" cy="97" rx="47" ry="7.5"/><path class="oO" d="M44 30Q48 24 53 30L80 78Q82 84 76 84H24Q18 84 21 78Z"/><path class="oO2" d="M53 30L80 78Q82 84 76 84H58Q66 62 49 27Q51 27 53 30Z"/><path class="oOl" d="M30 52Q34 45 39 51L64 92Q67 99 60 99H12Q5 99 8 92Z"/><path class="oO" d="M39 51L64 92Q67 99 60 99H42Q52 78 35 48Q37 48 39 51Z"/><path class="oOl" d="M82 50Q86 44 91 50L113 92Q116 99 109 99H64Q57 99 60 92Z"/><path class="oO" d="M91 50L113 92Q116 99 109 99H92Q102 76 87 47Q89 47 91 50Z"/><g class="oO3 kd"><circle cx="26" cy="82" r="2.600"/><circle cx="36" cy="74" r="2.200"/><circle cx="78" cy="84" r="2.600"/><circle cx="86" cy="72" r="2.200"/></g>',
  'hammour':
      '<ellipse class="oP2" cx="60" cy="101" rx="59" ry="11"/><ellipse class="oP" cx="60" cy="97" rx="59" ry="11.5"/><ellipse class="oP2" cx="60" cy="97" rx="48" ry="7.5"/><path class="oG2" d="M10 88Q2 70 18 62Q22 74 30 80ZM104 92Q116 80 106 66Q94 74 92 84Z"/><path class="oG3" d="M106 66Q116 80 104 92L99 88Q108 78 106 66Z"/><path class="oC" d="M8 78C18 54 46 42 72 54C80 58 86 64 92 70L112 52Q118 74 110 96L92 82C76 100 30 104 8 78Z"/><path class="oC2" d="M92 82C76 100 30 104 8 78Q50 92 92 72L112 52Q118 74 110 96Z"/><path class="oO2" d="M44 50Q54 36 74 42L72 54Q58 48 44 50Z"/><path class="sO3 sW2" d="M42 62L50 86M56 58L64 84M70 60L76 80" stroke-width="4.500"/><circle class="oP" cx="24" cy="72" r="5.500"/><circle class="oK" cx="23" cy="72" r="3"/><circle class="oY" cx="52" cy="98" r="11"/><circle class="oP" cx="52" cy="98" r="8"/><path class="sY kd" d="M52 91V105M45 98H59" stroke-width="2.600"/>',
  'fattoush':
      '<path class="oG2" d="M12 64Q4 46 22 44Q22 30 38 36Q46 24 58 34Q72 22 80 36Q98 30 98 46Q114 50 106 66Q60 84 12 64Z"/><path class="oG3" d="M80 36Q98 30 98 46Q114 50 106 66Q90 72 72 74Q96 58 80 36Z"/><path class="oOl" d="M36 46L58 30L62 54Z"/><path class="oO" d="M58 30L62 54L50 50.500Z"/><path class="oOl" d="M78 52L100 44L94 66Z"/><circle class="oO2" cx="30" cy="57" r="10"/><path class="oO3" d="M34 48A10 10 0 0 1 26 66Q36 62 34 48Z"/><circle class="oO2" cx="68" cy="61" r="9"/><circle class="oR" cx="48" cy="62" r="8"/><circle class="oP" cx="48" cy="62" r="5.500"/><path class="sG kd" d="M18 54Q22 48 28 46M84 42Q90 42 94 46" stroke-width="3"/><path class="oB" d="M14 66H106C106 92 92 108 78 110H42C28 108 14 92 14 66Z"/><path class="oB2" d="M84 66H106C106 92 92 108 78 110H58C76 104 86 88 84 66Z"/><path class="sP" d="M23 76Q26 90 36 98" stroke-width="4.5" opacity="0.5"/>',
  'hummus':
      '<ellipse class="oP2" cx="60" cy="101" rx="58" ry="11"/><ellipse class="oP" cx="60" cy="97" rx="58" ry="11.5"/><ellipse class="oP2" cx="60" cy="97" rx="47" ry="7.5"/><path class="oC" d="M12 92C16 74 38 68 60 68S104 74 108 92Q104 104 60 104T12 92Z"/><path class="oC2" d="M84 71Q106 77 108 92Q104 104 62 104Q96 94 84 71Z"/><ellipse class="oY2" cx="58" cy="81" rx="28" ry="8"/><ellipse class="oY" cx="55" cy="80" rx="22" ry="5"/><circle class="oOl" cx="46" cy="76" r="6"/><circle class="oOl" cx="60" cy="74" r="6.500"/><circle class="oO" cx="70" cy="78" r="5.500"/><g class="oG2 kd"><path d="M28 86Q34 82 37 87Q32 91 28 86ZM82 88Q88 84 91 89Q86 93 82 88Z"/></g><g class="oO2 kd"><circle cx="22" cy="90" r="2"/><circle cx="44" cy="95" r="2"/><circle cx="70" cy="95" r="2"/></g>',
  'chicken':
      '<path class="sP" d="M68 74L90 98" stroke-width="13"/><circle class="oP" cx="88" cy="104" r="8.500"/><circle class="oP" cx="98" cy="94" r="8.500"/><path class="oO" d="M14 44C14 20 40 10 60 20C84 30 88 62 74 78C58 92 14 80 14 44Z"/><path class="oO2" d="M62 21C84 32 88 62 74 78C66 85 52 86 40 81C66 78 80 48 62 21Z"/><path class="sOl" d="M26 44Q28 32 40 28" stroke-width="6"/>',
  'bread':
      '<path class="oP2" d="M8 92Q8 110 60 112T112 92Z"/><ellipse class="oO2" cx="62" cy="92" rx="52" ry="14"/><ellipse class="oOl" cx="62" cy="87" rx="52" ry="14"/><ellipse class="oO2" cx="58" cy="78" rx="52" ry="14"/><ellipse class="oOl" cx="58" cy="73" rx="52" ry="14"/><path class="oO" d="M6 61A54 16 0 0 1 114 61Q114 70 62 72T6 61Z"/><ellipse class="oOl" cx="60" cy="56" rx="54" ry="17"/><g class="oO"><ellipse cx="38" cy="52" rx="9" ry="3.600"/><ellipse cx="66" cy="60" rx="11" ry="4"/><ellipse cx="82" cy="49" rx="8" ry="3"/><ellipse class="kd" cx="28" cy="61" rx="5" ry="2"/><ellipse class="kd" cx="58" cy="46" rx="5" ry="2"/></g>',
  'banana':
      '<path class="oY2" d="M98 24C106 62 84 104 34 108Q20 108 18 100C60 98 80 66 84 28Z"/><path class="oY" d="M88 20C88 58 64 92 18 92Q8 92 10 102Q16 112 36 110C84 104 108 62 100 20Z"/><path class="oY2" d="M94 20H100C108 62 84 104 36 110Q24 111 17 108C70 102 98 64 94 20Z"/><path class="oK" d="M86 10H100L101 22H87ZM10 93Q4 98 9 106L16 104Q12 98 15 92Z"/>',
  'maamoul':
      '<path class="oR2" d="M14 40L26 24H94L106 40V112H14Z"/><path class="oR" d="M14 40H86V112H14Z"/><path class="oR3" d="M14 40L26 24H94L86 40Z"/><path class="oP" d="M22 50H78V76H22Z"/><path class="oOl" d="M30 72Q28 60 38 56H62Q72 60 70 72Z"/><path class="oO" d="M58 56H62Q72 60 70 72H60Q64 64 58 56Z"/><path class="sO2 kd" d="M38 62V70M46 60V70M54 60V70M62 62V70" stroke-width="2.600"/>',
  'plate':
      '<ellipse class="oP2" cx="60" cy="101" rx="54" ry="11"/><ellipse class="oP" cx="60" cy="97" rx="54" ry="11.5"/><ellipse class="oP2" cx="60" cy="97" rx="43" ry="7.5"/>',
  'rice':
      '<path class="oP" d="M26 30Q12 60 16 100Q17 112 30 112H90Q103 112 104 100Q108 60 94 30Z"/><path class="oP2" d="M76 30H94Q108 60 104 100Q103 112 90 112H66Q88 80 76 30Z"/><path class="oG2" d="M15 64Q60 74 105 64V90Q60 100 15 90Z"/><path class="oG3" d="M84 68Q96 66 105 64V90Q94 93 82 94.500Q86 80 84 68Z"/><path class="oP" d="M26 30Q20 14 32 12L44 20L60 12L76 20L88 12Q100 14 94 30Q60 40 26 30Z"/><path class="oP2" d="M78 20L88 12Q100 14 94 30Q86 32.500 77 33.500Q82 26 78 20Z"/>',
  'flour':
      '<path class="oW" d="M26 30Q12 60 16 100Q17 112 30 112H90Q103 112 104 100Q108 60 94 30Z"/><path class="oW2" d="M76 30H94Q108 60 104 100Q103 112 90 112H66Q88 80 76 30Z"/><path class="oP" d="M15 64Q60 74 105 64V90Q60 100 15 90Z"/><path class="oP2" d="M84 68Q96 66 105 64V90Q94 93 82 94.500Q86 80 84 68Z"/><path class="oW" d="M26 30Q20 14 32 12L44 20L60 12L76 20L88 12Q100 14 94 30Q60 40 26 30Z"/><path class="oW2" d="M78 20L88 12Q100 14 94 30Q86 32.500 77 33.500Q82 26 78 20Z"/>',
  'lentils':
      '<path class="oP" opacity=".7" d="M30 30Q24 36 24 46V100Q24 112 36 112H84Q96 112 96 100V46Q96 36 90 30Z"/><path class="oO" d="M29 52H91V99Q91 107 83 107H37Q29 107 29 99Z"/><path class="oO2" d="M74 52H91V99Q91 107 83 107H62Q78 90 74 52Z"/><g class="oO3 kd"><circle cx="40" cy="64" r="3.600"/><circle cx="56" cy="72" r="3.600"/><circle cx="42" cy="84" r="3.600"/><circle cx="62" cy="92" r="3.600"/><circle cx="68" cy="60" r="3.600"/></g><rect class="oW" x="26" y="14" width="68" height="18" rx="6"/><path class="oW2" d="M74 14H88Q94 14 94 20V26Q94 32 88 32H74Z"/><path class="sP" d="M35 44V92" stroke-width="4.5" opacity="0.6"/>',
  'fish':
      '<path class="oB" d="M6 66C18 36 54 26 84 54L110 34Q116 64 110 96L84 78C56 106 18 96 6 66Z"/><path class="oB2" d="M84 78C56 106 18 96 6 66Q46 84 84 66L110 34Q116 64 110 96Z"/><path class="oB3" d="M40 36Q54 20 74 30L72 46Q56 34 40 36Z"/><circle class="oP" cx="26" cy="60" r="7"/><circle class="oK" cx="25" cy="60" r="3.600"/><path class="sBl kd" d="M44 52Q52 62 46 74M58 52Q66 62 60 76" stroke-width="4"/>',
  'tomato':
      '<path class="oO2" d="M60 36C92 20 112 42 108 70C104 98 84 112 60 110C36 112 16 98 12 70C8 42 28 20 60 36Z"/><path class="oO3" d="M88 30C106 36 111 54 108 70C104 98 84 112 60 110C90 98 100 62 88 30Z"/><path class="oG3" d="M60 40L40 48L46 34L30 26L50 24L60 8L70 24L90 26L74 34L80 48Z"/><path class="sP" d="M24 66Q24 54 32 48" stroke-width="5.5" opacity="0.5"/>',
  'onion':
      '<path class="oOl" d="M60 12Q64 30 84 42C106 54 108 84 90 100Q76 112 60 112T30 100C12 84 14 54 36 42Q56 30 60 12Z"/><path class="oO" d="M60 12Q64 30 84 42C106 54 108 84 90 100Q76 112 60 112C92 90 84 54 60 12Z"/><path class="sO2 kd" d="M50 40Q30 64 44 104M62 40Q62 76 60 106" stroke-width="3.400"/><path class="sP" d="M26 66Q28 56 36 52" stroke-width="4.5" opacity="0.6"/>',
  'lemon':
      '<path class="oY" d="M12 76C6 70 8 62 18 62C28 34 66 24 90 44C100 42 108 46 108 54C116 84 92 110 60 108C40 108 24 96 20 84Z"/><path class="oY2" d="M90 44C100 42 108 46 108 54C116 84 92 110 60 108C48 108 38 104 30 98C76 100 98 74 90 44Z"/><path class="sP" d="M34 62Q42 50 56 46" stroke-width="5.5" opacity="0.6"/>',
  'herbs':
      '<path class="sG3" d="M60 110L42 60M60 110V46M60 110L80 58" stroke-width="6"/><path class="oG2" d="M44 66Q20 72 14 52Q4 40 18 32Q22 14 38 24Q54 22 54 40Q58 58 44 66Z"/><path class="oG2" d="M80 64Q100 72 106 54Q118 44 106 34Q102 16 86 24Q70 22 70 40Q66 56 80 64Z"/><path class="oG3" d="M60 52Q40 46 44 30Q44 8 60 8Q78 8 76 30Q80 46 60 52Z"/><path class="oR" d="M46 86H74L72 98H48Z"/><path class="oR2" d="M62 86H74L72 98H62Z"/>',
  'wheat':
      '<path class="sY2" d="M60 112V34" stroke-width="6"/><g class="oY"><ellipse cx="60" cy="18" rx="9" ry="15"/><ellipse cx="42" cy="36" rx="8" ry="15" transform="rotate(-30 42 36)"/><ellipse cx="42" cy="60" rx="8" ry="15" transform="rotate(-30 42 60)"/><ellipse cx="42" cy="84" rx="8" ry="15" transform="rotate(-30 42 84)"/></g><g class="oY2"><ellipse cx="78" cy="36" rx="8" ry="15" transform="rotate(30 78 36)"/><ellipse cx="78" cy="60" rx="8" ry="15" transform="rotate(30 78 60)"/><ellipse cx="78" cy="84" rx="8" ry="15" transform="rotate(30 78 84)"/></g>',
  'honey':
      '<path class="oP" opacity=".7" d="M30 30Q24 36 24 46V100Q24 112 36 112H84Q96 112 96 100V46Q96 36 90 30Z"/><path class="oY" d="M29 52H91V99Q91 107 83 107H37Q29 107 29 99Z"/><path class="oY2" d="M74 52H91V99Q91 107 83 107H62Q78 90 74 52Z"/><path class="oP" d="M24 62H96V94H24Z"/><path class="oP2" d="M78 62H96V94H76Q80 78 78 62Z"/><path class="oO" d="M60 66L70 72V84L60 90L50 84V72Z"/><path class="oY" d="M60 71L66 74.500V81.500L60 85L54 81.500V74.500Z"/><rect class="oW" x="26" y="14" width="68" height="18" rx="6"/><path class="oW2" d="M74 14H88Q94 14 94 20V26Q94 32 88 32H74Z"/><path class="sP" d="M35 44V92" stroke-width="4.5" opacity="0.6"/>',
  'oil':
      '<path class="oP" opacity=".7" d="M48 26H72V44Q90 52 90 70V102Q90 112 80 112H40Q30 112 30 102V70Q30 52 48 44Z"/><path class="oY" d="M35 74Q48 68 60 73T85 72V100Q85 107 78 107H42Q35 107 35 100Z"/><path class="oY2" d="M70 74Q78 74 85 72V100Q85 107 78 107H60Q74 94 70 74Z"/><rect class="oG3" x="46" y="8" width="28" height="20" rx="5"/><path class="sP" d="M41 70V94" stroke-width="5" opacity=".7"/>',
};

const icons = <String, String>{
  'plus': '<path d="M12 4.5V19.5M4.5 12H19.5"/>',
  'minus': '<path d="M4.5 12H19.5"/>',
  'check': '<path d="M4.5 12.8L9.8 18L19.5 6.5"/>',
  'close': '<path d="M6 6L18 18M18 6L6 18"/>',
  'back': '<path d="M14.5 4.5L7 12L14.5 19.5"/>',
  'chevron': '<path d="M9.5 4.5L17 12L9.5 19.5"/>',
  'arrow': '<path d="M4 12H19.5M13 5.5L19.5 12L13 18.5"/>',
  'down': '<path d="M4.5 9L12 16.5L19.5 9"/>',
  'search':
      '<circle cx="10.5" cy="10.5" r="6.5"/><path d="M15.5 15.5L20.5 20.5"/>',
  'barcode':
      '<path stroke-width="2.6" d="M4 5.5V18.5M8.5 5.5V18.5M12 5.5V18.5M16 5.5V18.5M20 5.5V18.5"/>',
  'camera':
      '<path class="k-f" d="M8 4.5H16L17.8 7.5H19A3.5 3.5 0 0 1 22.5 11V17A3.5 3.5 0 0 1 19 20.5H5A3.5 3.5 0 0 1 1.5 17V11A3.5 3.5 0 0 1 5 7.5H6.2Z"/><circle class="k-h" cx="12" cy="13.5" r="4.2"/>',
  'mic':
      '<path class="k-f" d="M12 1.8A4.2 4.2 0 0 1 16.2 6V11A4.2 4.2 0 0 1 7.8 11V6A4.2 4.2 0 0 1 12 1.8Z"/><path stroke-width="2.6" d="M4.5 11.5A7.5 7.5 0 0 0 19.5 11.5M12 19V22"/>',
  'send': '<path d="M12 20V4.5M5.5 11L12 4.5L18.5 11"/>',
  'bell':
      '<path class="k-f" d="M12 2A7 7 0 0 1 19 9V13L21 16.5Q21.5 18 20 18H4Q2.5 18 3 16.5L5 13V9A7 7 0 0 1 12 2ZM9 19.8H15A3 3 0 0 1 9 19.8Z"/>',
  'more':
      '<g class="k-f"><circle cx="5" cy="12" r="2.3"/><circle cx="12" cy="12" r="2.3"/><circle cx="19" cy="12" r="2.3"/></g>',
  'edit':
      '<path class="k-f" d="M15.5 3.5A2.6 2.6 0 0 1 19.2 3.5L20.5 4.8A2.6 2.6 0 0 1 20.5 8.5L9 20L3.8 21.2Q2.6 21.4 2.8 20.2L4 15Z"/>',
  'trash':
      '<path d="M4 6.5H20M9.5 3.5H14.5"/><path class="k-f" d="M5.5 9H18.5L17.6 19Q17.3 21.5 15 21.5H9Q6.7 21.5 6.4 19Z"/>',
  'undo': '<path d="M8.5 4.5L4 9L8.5 13.5M4.5 9H14A5.5 5.5 0 0 1 14 20H9"/>',
  'streak':
      '<path d="M2.5 18Q5 7.5 8.5 18Q12 4 16 18"/><circle class="k-f" cx="20.5" cy="17.5" r="2.3"/>',
  'moon':
      '<path class="k-f" d="M13.5 2.5A9.8 9.8 0 1 0 21.5 15.8A8.6 8.6 0 0 1 13.5 2.5Z"/>',
  'settings':
      '<path d="M3 7.5H11M19 7.5H21M3 16.5H5M13 16.5H21"/><circle cx="15" cy="7.5" r="3"/><circle cx="9" cy="16.5" r="3"/>',
  'lock':
      '<path d="M7.5 11V7.5A4.5 4.5 0 0 1 16.5 7.5V11"/><path class="k-f" d="M6.5 10H17.5A2.5 2.5 0 0 1 20 12.5V19A2.5 2.5 0 0 1 17.5 21.5H6.5A2.5 2.5 0 0 1 4 19V12.5A2.5 2.5 0 0 1 6.5 10Z"/>',
  'share':
      '<path d="M12 15V3.5M7 8L12 3.5L17 8M4.5 13V17.5A3 3 0 0 0 7.5 20.5H16.5A3 3 0 0 0 19.5 17.5V13"/>',
  'drop':
      '<path class="k-f" d="M12 1.8C16 7 19.5 10.5 19.5 15A7.5 7.5 0 0 1 4.5 15C4.5 10.5 8 7 12 1.8Z"/>',
  'person':
      '<path class="k-f" d="M12 2.5A4.7 4.7 0 1 1 12 11.9A4.7 4.7 0 1 1 12 2.5ZM3 21.5C3 16.5 7 13.8 12 13.8S21 16.5 21 21.5Z"/>',
  'people':
      '<path class="k-f" d="M8.5 4A4 4 0 1 1 8.5 12A4 4 0 1 1 8.5 4ZM1 20.5C1 16 4.3 13.8 8.5 13.8S16 16 16 20.5ZM16.5 5.5A3.3 3.3 0 1 1 16.5 12.1Q14.8 12 14.2 11Q15.6 8.5 14.3 6.200Q15.2 5.5 16.5 5.5ZM18.300 20.5H23C23 16.5 20.5 14 16.8 13.800Q18.5 16.500 18.300 20.5Z"/>',
  'today':
      '<path class="k-f" d="M12 4.5A8 8 0 0 1 20 12.5V14H4V12.5A8 8 0 0 1 12 4.5ZM3.5 16.5H20.5A1.6 1.6 0 0 1 20.5 19.7H3.5A1.6 1.6 0 0 1 3.5 16.5Z"/>',
  'food':
      '<path class="k-f" d="M2.5 11H21.5C21.5 15.5 19 18.5 16 19.5V20Q16 21 15 21H9Q8 21 8 20V19.5C5 18.5 2.5 15.5 2.5 11ZM6 9C6 5.5 8.5 3 12 3S18 5.5 18 9Z"/>',
  'train':
      '<path class="k-f" d="M6.5 5H8A2 2 0 0 1 10 7V10.3H14V7A2 2 0 0 1 16 5H17.5A2 2 0 0 1 19.5 7V8H20.5A2 2 0 0 1 22.5 10V14A2 2 0 0 1 20.5 16H19.5V17A2 2 0 0 1 17.5 19H16A2 2 0 0 1 14 17V13.7H10V17A2 2 0 0 1 8 19H6.5A2 2 0 0 1 4.5 17V16H3.5A2 2 0 0 1 1.5 14V10A2 2 0 0 1 3.5 8H4.5V7A2 2 0 0 1 6.5 5Z"/>',
  'progress':
      '<path class="k-f" d="M1.5 9.5C5.5 6 8 7.5 10.5 10.5S16.5 15.5 22.5 14.5V18A3 3 0 0 1 19.5 21H4.5A3 3 0 0 1 1.5 18ZM17.5 4.5A3.3 3.3 0 1 1 17.5 11.1A3.3 3.3 0 1 1 17.5 4.5Z"/>',
  'list': '<path d="M4 6.5H20M4 12H20M4 17.5H14"/>',
  'mark': '<path d="M6.5 4.5H17.5V20L12 15.8L6.5 20Z"/>',
  'marked':
      '<path class="k-f" stroke="currentColor" d="M6.5 4.5H17.5V20L12 15.8L6.5 20Z"/>',
  'habit':
      '<path class="k-f" d="M7 2.5H17A4.5 4.5 0 0 1 21.5 7V17A4.5 4.5 0 0 1 17 21.5H7A4.5 4.5 0 0 1 2.5 17V7A4.5 4.5 0 0 1 7 2.5Z"/><path class="k-h" d="M7.5 12.5L10.8 15.7L16.5 8.8" stroke-width="2.8"/>',
};

/// Icons that point somewhere, and so turn around in Arabic.
const mirroredIcons = {
  'back',
  'chevron',
  'arrow',
  'undo',
  'progress',
  'list',
  'streak',
};

/// His head, looking over an edge. In a 64 by 55 box.
const headDrawing =
    '<path class="k-ear2" d="M38 30C39 18 44 9 51 9C59 10 60 19 55 25C52 27 50 22 47 25L46 33Z" fill="var(--p3)"/><g class="k-ear1"><path d="M30 31C25 17 20 2 12 3C5 5 11 24 20 34Z" fill="var(--p1)"/><path d="M24 27C21 18 17 9 14 10C11 12 15 22 20 29Z" fill="var(--p2)"/></g><path d="M8 55C8 36 18 26 32 26C46 26 56 36 56 55Z" fill="var(--p1)"/><circle cx="25" cy="41" r="8" fill="var(--pw)"/><circle cx="42" cy="41" r="7" fill="var(--pw)"/><g class="k-pup"><circle cx="27" cy="42" r="4.6" fill="var(--pk)"/><circle cx="43.5" cy="42" r="4.1" fill="var(--pk)"/></g><path d="M16 38A9 9 0 0 1 34 38ZM34.5 38A8 8 0 0 1 50 38Z" fill="var(--p2)"/>';
