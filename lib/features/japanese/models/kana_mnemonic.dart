import 'package:lingua/features/japanese/models/kana_model.dart';

/// Mẹo nhớ 1 chữ Kana: hình [emoji] + câu gợi nhớ theo hình dáng chữ.
class KanaMnemonic {
  const KanaMnemonic(this.emoji, this.vi, this.en);

  final String emoji;
  final String vi;
  final String en;

  String textFor(String languageCode) => languageCode == 'vi' ? vi : en;

  /// Mẹo của [kana]. Âm đục (が, ぱ…) = mẹo của chữ gốc + dấu ゛/゜.
  static KanaMnemonic? of(Kana kana) {
    final own = _data[kana.char];
    if (own != null) return own;
    final code = kana.char.codeUnitAt(0);
    for (final (offset, mark) in const [(1, '゛'), (2, '゜')]) {
      final base = String.fromCharCode(code - offset);
      final b = _data[base];
      if (b != null && _isVoiced(base, offset)) {
        return KanaMnemonic(
          b.emoji,
          'Là $base thêm dấu $mark — ${b.vi}',
          '$base plus the $mark mark — ${b.en}',
        );
      }
    }
    return null;
  }

  /// [base] + [offset] có đúng là âm đục của [base] không (か+1 = が, は+2 = ぱ).
  static bool _isVoiced(String base, int offset) =>
      offset == 1 ? _voiceable.contains(base) : _halfVoiceable.contains(base);

  static const _voiceable =
      'かきくけこさしすせそたちつてとはひふへほ'
      'カキクケコサシスセソタチツテトハヒフヘホ';
  static const _halfVoiceable = 'はひふへほハヒフヘホ';

  static const _data = <String, KanaMnemonic>{
    // ─── Hiragana ───
    'あ': KanaMnemonic(
      '🅰️',
      'Nhìn kỹ có chữ "a" viết thường nằm bên trong, bị một dấu + đè lên.',
      'Look closely: a lowercase "a" sits inside, with a cross on top.',
    ),
    'い': KanaMnemonic(
      '🥢',
      'Hai nét đứng cạnh nhau như hai chữ "i i" (hay đôi đũa).',
      'Two strokes side by side, like "ii" or a pair of chopsticks.',
    ),
    'う': KanaMnemonic(
      '🤢',
      'Người cúi gập ôm bụng đau, kêu "u… u…".',
      'Someone doubled over with a stomach ache, moaning "ooh".',
    ),
    'え': KanaMnemonic(
      '🕺',
      'Người đội mũ đang nhảy, chân co lên — "ê, nhìn kìa!".',
      'A dancer in a hat kicking a leg up — "eh, look!"',
    ),
    'お': KanaMnemonic(
      '⛳',
      'Gậy golf vừa đánh, quả bóng bay vọt bên phải — "ô, vào lỗ!".',
      'A golf club swing with the ball flying off right — "oh, hole in one!"',
    ),
    'か': KanaMnemonic(
      '🗡️',
      'Kiếm sĩ vung kiếm, chém ra một vệt — hô "ka!".',
      'A swordsman slashes, leaving a streak — "ka!"',
    ),
    'き': KanaMnemonic(
      '🔑',
      'Chiếc chìa khoá (key → ki) có hai răng ngang.',
      'A key (ki) with two teeth across the top.',
    ),
    'く': KanaMnemonic(
      '🐦',
      'Cái mỏ chim cu (ku) đang há ra kêu "cúc cu".',
      'A cuckoo bird\'s open beak calling "ku-ku".',
    ),
    'け': KanaMnemonic(
      '🪜',
      'Cây cột bên trái, chiếc thang kê (ke) bên phải.',
      'A post on the left with a ladder propped (ke) on the right.',
    ),
    'こ': KanaMnemonic(
      '🪱',
      'Hai con giun nằm co (ko) song song.',
      'Two worms curled up (ko) lying side by side.',
    ),
    'さ': KanaMnemonic(
      '🤸',
      'Người trượt chân sa (sa) xuống, tay chống đất.',
      'Someone slipping down (sa), hand on the ground.',
    ),
    'し': KanaMnemonic(
      '🪝',
      'Cái móc câu hình chữ J ngược — đọc "shi" gần như "xi".',
      'A fishing hook like a backwards J — "she".',
    ),
    'す': KanaMnemonic(
      '🌀',
      'Sợi dây xích đu (su) xoắn một vòng ở giữa.',
      'A swing (su) rope with a loop twisted in the middle.',
    ),
    'せ': KanaMnemonic(
      '🚜',
      'Chiếc xe (se) nhìn nghiêng có càng nhô lên.',
      'A tractor seen from the side with its arm raised — "say".',
    ),
    'そ': KanaMnemonic(
      '🧵',
      'Sợi chỉ khâu zíc zắc, các mũi so (so) le nhau.',
      'A zig-zag sewing (so) thread.',
    ),
    'た': KanaMnemonic(
      '🔤',
      'Giống chữ "t" và "a" viết liền nhau → ta.',
      'Looks like the letters "t" and "a" written together → ta.',
    ),
    'ち': KanaMnemonic(
      '👉',
      'Giống số 5 lật ngược, ngón tay chỉ (chi) sang trái.',
      'Like a flipped number 5 — a cheerleader (chi) pose.',
    ),
    'つ': KanaMnemonic(
      '🌊',
      'Một ngọn sóng thần (tsunami → tsu) cuộn lại.',
      'One curling wave — tsunami (tsu).',
    ),
    'て': KanaMnemonic(
      '🎾',
      'Cây vợt tennis (te) cầm nghiêng.',
      'A tennis (te) racket held at an angle.',
    ),
    'と': KanaMnemonic(
      '📌',
      'Chiếc đinh to (to) đóng nghiêng vào ngón chân (toe).',
      'A big nail stuck into a toe (to).',
    ),
    'な': KanaMnemonic(
      '🌿',
      'Cành cây (dấu +) treo một quả na (na) tròn bên dưới.',
      'A branch (+) with a round fruit hanging below — "na".',
    ),
    'に': KanaMnemonic(
      '🦵',
      'Nét đứng là cái chân, hai nét ngang bên cạnh là đầu gối (knee → ni).',
      'A leg with a knee (ni) beside it.',
    ),
    'ぬ': KanaMnemonic(
      '🍜',
      'Đôi đũa gắp sợi mì (noodle → nu) xoắn vòng có đuôi.',
      'Chopsticks twirling noodles (nu) with a loop at the end.',
    ),
    'ね': KanaMnemonic(
      '🐈',
      'Con mèo (neko → ne) ngồi, đuôi cuộn tròn.',
      'A cat (neko → ne) sitting with its tail curled.',
    ),
    'の': KanaMnemonic(
      '🚫',
      'Biển cấm "No" — vòng tròn có gạch chéo.',
      'A "No" sign — a circle with a slash.',
    ),
    'は': KanaMnemonic(
      '😄',
      'Giống chữ "H" và "a" đứng cạnh nhau, cười "ha ha".',
      'Looks like "H" next to "a" — laughing "ha ha".',
    ),
    'ひ': KanaMnemonic(
      '😁',
      'Một nụ cười toe toét "hi hi".',
      'A big grin — "hee hee".',
    ),
    'ふ': KanaMnemonic(
      '🗻',
      'Núi Phú Sĩ (Fuji → fu) với mây bay hai bên.',
      'Mount Fuji (fu) with clouds on each side.',
    ),
    'へ': KanaMnemonic(
      '⛰️',
      'Một ngọn đồi nhỏ — leo lên "hê".',
      'A little hill — "hey", climb it.',
    ),
    'ほ': KanaMnemonic(
      '🤧',
      'Giống は thêm một gạch trên đầu — đội nón vì bị ho (ho).',
      'Like は with an extra line on top — wrapped up with a cough, "ho".',
    ),
    'ま': KanaMnemonic(
      '🤱',
      'Mẹ (ma) dang hai tay ngang, em bé cuộn tròn bên dưới.',
      'Mama (ma) with arms out, a baby curled below.',
    ),
    'み': KanaMnemonic(
      '🎵',
      'Giống số 21 viết tay — nốt "mi".',
      'Looks like a handwritten 21 — "me".',
    ),
    'む': KanaMnemonic(
      '🐄',
      'Con bò có sừng và đuôi, kêu "mù-u".',
      'A cow with horn and tail going "moo".',
    ),
    'め': KanaMnemonic(
      '👁️',
      'Con mắt (目 me) có lông mi chéo.',
      'An eye (目 me) with lashes crossing.',
    ),
    'も': KanaMnemonic(
      '🎣',
      'Lưỡi câu có hai ngấn thả xuống mò (mo) cá.',
      'A fishhook with two notches, fishing for more (mo).',
    ),
    'や': KanaMnemonic(
      '🐂',
      'Con bò Tây Tạng (yak → ya) với cặp sừng nhọn.',
      'A yak (ya) with pointed horns.',
    ),
    'ゆ': KanaMnemonic(
      '🐟',
      'Con cá bơi vòng (yu) — có thân, vây và đuôi.',
      'A fish swimming in a U-turn (yu).',
    ),
    'よ': KanaMnemonic(
      '🪀',
      'Cái yo-yo treo trên sợi dây.',
      'A yo-yo hanging on its string.',
    ),
    'ら': KanaMnemonic(
      '🐇',
      'Con thỏ (rabbit → ra) ngồi, tai dựng phía trên.',
      'A rabbit (ra) sitting with an ear up.',
    ),
    'り': KanaMnemonic(
      '🌾',
      'Hai cây lúa (rice → ri) dài — như い kéo dài xuống.',
      'Two long rice (ri) stalks — like a stretched い.',
    ),
    'る': KanaMnemonic(
      '➰',
      'Như ろ nhưng có vòng tròn ở đuôi — vòng lặp (loop → ru).',
      'Like ろ with a loop (ru) at the end.',
    ),
    'れ': KanaMnemonic(
      '🦵',
      'Giống ね nhưng không cuộn đuôi, duỗi thẳng chân "rê".',
      'Like ね without the curl — a leg kicked straight, "re".',
    ),
    'ろ': KanaMnemonic(
      '🛣️',
      'Như số 3 viết tay — con đường (road → ro) không có vòng.',
      'Like a handwritten 3 — a road (ro) with no loop.',
    ),
    'わ': KanaMnemonic(
      '😮',
      'Như れ nhưng đuôi uốn cong vào trong — "oa (wa)!".',
      'Like れ with the tail curving in — "wa!"',
    ),
    'を': KanaMnemonic(
      '🏄',
      'Người lướt sóng cưỡi trên ngọn sóng — "wô (wo)".',
      'A surfer riding a wave — "whoa (wo)".',
    ),
    'ん': KanaMnemonic(
      '〽️',
      'Giống chữ "n" viết tay.',
      'Looks like a handwritten "n".',
    ),
    // ─── Katakana ───
    'ア': KanaMnemonic(
      '🪓',
      'Chữ "A" bị gãy, nghiêng như cây rìu.',
      'A broken letter "A", like an axe.',
    ),
    'イ': KanaMnemonic(
      '🧍',
      'Bộ nhân đứng 亻 — một người (I = tôi) đứng nghiêng.',
      'The person radical 亻 — "I" standing at a tilt.',
    ),
    'ウ': KanaMnemonic(
      '🤢',
      'Như う nhưng đội thêm cái mũ vuông.',
      'Like う wearing a square hat.',
    ),
    'エ': KanaMnemonic(
      '🏗️',
      'Giống chữ "I" in hoa — thanh dầm thang máy (elevator → e).',
      'Like a capital "I" — an elevator (e) beam.',
    ),
    'オ': KanaMnemonic(
      '🙌',
      'Người giơ tay kêu "ô!" — giống お bỏ vòng tròn.',
      'Someone throwing arms up, "oh!" — お without the loop.',
    ),
    'カ': KanaMnemonic(
      '💪',
      'Giống か bỏ dấu chấm — cũng là chữ 力 (lực, sức mạnh).',
      'か without the dash — also 力 (power).',
    ),
    'キ': KanaMnemonic(
      '🔑',
      'Giống き bỏ nét cong dưới — vẫn là chìa khoá (key).',
      'き without the bottom curve — still a key (ki).',
    ),
    'ク': KanaMnemonic(
      '🪺',
      'Như く (mỏ chim cu) có thêm mái che phía trên.',
      'Like く (cuckoo beak) with a roof over it.',
    ),
    'ケ': KanaMnemonic(
      '🔤',
      'Giống chữ "K" nghiêng — "ke".',
      'Like a slanted letter "K" — "ke".',
    ),
    'コ': KanaMnemonic(
      '📦',
      'Góc vuông của chiếc hộp — こ nối lại thành vuông.',
      'The corner of a box — こ joined into a square.',
    ),
    'サ': KanaMnemonic(
      '🎋',
      'Như さ gọn lại — cây sào (sa) có hai cọc.',
      'A neater さ — a pole with two posts, "sa".',
    ),
    'シ': KanaMnemonic(
      '😊',
      'Hai giọt bên TRÁI, nét cuối hất từ DƯỚI LÊN — mặt cười "shi".',
      'Two drops on the LEFT, last stroke sweeps UP — a smiling face, "she".',
    ),
    'ス': KanaMnemonic(
      '⛸️',
      'Người trượt băng (skate → su) ngả về sau.',
      'A skater (su) leaning back.',
    ),
    'セ': KanaMnemonic(
      '🚜',
      'Giống せ — chiếc xe (se) có càng.',
      'Like せ — a tractor with its arm up.',
    ),
    'ソ': KanaMnemonic(
      '🪡',
      'Hai nét so (so) le, nét dài kéo từ TRÊN XUỐNG.',
      'Two strokes; the long one goes DOWN from the top — "so".',
    ),
    'タ': KanaMnemonic(
      '🏷️',
      'Như ク thêm một gạch ở giữa — cái thẻ (tag → ta).',
      'Like ク with a line inside — a tag (ta).',
    ),
    'チ': KanaMnemonic(
      '🧀',
      'Giống chữ 千 (thiên – nghìn) — "chi".',
      'Looks like 千 (thousand) — cheese (chi).',
    ),
    'ツ': KanaMnemonic(
      '🌊',
      'Hai giọt ở TRÊN, nét cuối đổ từ TRÊN XUỐNG như sóng thần (tsu).',
      'Two drops on TOP, last stroke falls DOWN like a tsunami (tsu).',
    ),
    'テ': KanaMnemonic(
      '📡',
      'Chữ "T" có một gạch phía trên — cột ăng-ten "te".',
      'A "T" with a line above — a TV antenna (te).',
    ),
    'ト': KanaMnemonic(
      '📌',
      'Giống と — cây cột với chiếc đinh to (to) cắm ngang.',
      'Like と — a post with a nail sticking out (toe).',
    ),
    'ナ': KanaMnemonic(
      '✝️',
      'Dấu thánh giá nghiêng — như な bỏ phần dưới.',
      'A tilted cross — な without the bottom.',
    ),
    'ニ': KanaMnemonic(
      '2️⃣',
      'Hai nét ngang = số 2 (二 ni).',
      'Two lines = the number two (二 ni).',
    ),
    'ヌ': KanaMnemonic(
      '🥢',
      'Như ス có thêm một nét chéo — đũa gắp mì (noodle → nu).',
      'Like ス with an extra slash — chopsticks in noodles (nu).',
    ),
    'ネ': KanaMnemonic(
      '🐈',
      'Như ね (mèo) đứng thẳng lên, có mũ trên đầu.',
      'Like ね (cat) standing upright with a hat.',
    ),
    'ノ': KanaMnemonic(
      '🚫',
      'Chỉ một nét chéo — nói "No" thật ngắn.',
      'A single slash — a short "No".',
    ),
    'ハ': KanaMnemonic(
      '😄',
      'Hai nét toả ra như miệng cười "ha" (giống số 八).',
      'Two strokes spreading like a laughing mouth, "ha" (like 八).',
    ),
    'ヒ': KanaMnemonic(
      '😁',
      'Như ひ bị bẻ vuông — người ngồi gác chân cười "hi".',
      'A squared-off ひ — someone sitting and grinning "hee".',
    ),
    'フ': KanaMnemonic(
      '🗻',
      'Chỉ còn nét trên cùng của ふ — đỉnh núi Phú Sĩ (fu).',
      'Just the top stroke of ふ — the peak of Mount Fuji (fu).',
    ),
    'ヘ': KanaMnemonic(
      '⛰️',
      'Giống hệt へ — ngọn đồi nhỏ "hê".',
      'Same as へ — a little hill, "hey".',
    ),
    'ホ': KanaMnemonic(
      '🌲',
      'Phần bên phải của ほ — cái cây có hai cành, "ho".',
      'The right side of ほ — a tree with two branches, "ho".',
    ),
    'マ': KanaMnemonic(
      '🎭',
      'Hình cái mặt nạ (mask → ma) có mũi nhọn.',
      'A mask (ma) with a pointed nose.',
    ),
    'ミ': KanaMnemonic(
      '3️⃣',
      'Ba nét nghiêng như số ba (みっつ mittsu) — "mi".',
      'Three slanted lines like three (mittsu) — "mi".',
    ),
    'ム': KanaMnemonic(
      '🐄',
      'Cái mũi con bò hình tam giác — "mù-u".',
      'A triangle cow nose going "moo".',
    ),
    'メ': KanaMnemonic(
      '❌',
      'Dấu X — nhắm mắt (me) lại.',
      'An X — closing an eye (me).',
    ),
    'モ': KanaMnemonic(
      '🎣',
      'Như も bỏ móc cong — lưỡi câu mò (mo) cá.',
      'Like も without the hook — fishing for more (mo).',
    ),
    'ヤ': KanaMnemonic(
      '🐂',
      'Giống や — con bò yak (ya) với một sừng.',
      'Like や — a yak (ya) with one horn.',
    ),
    'ユ': KanaMnemonic(
      '🔤',
      'Chữ "U" (yu) bị bẻ vuông và nằm ngang.',
      'A squared-off "U" (yu) lying on its side.',
    ),
    'ヨ': KanaMnemonic(
      '🔤',
      'Chữ "E" quay ngược — "yo".',
      'A backwards "E" — "yo".',
    ),
    'ラ': KanaMnemonic(
      '🐇',
      'Như ら bỏ nét trái — con thỏ (ra) chỉ còn tai.',
      'Like ら without the left stroke — just the rabbit (ra) ear.',
    ),
    'リ': KanaMnemonic(
      '🌾',
      'Giống り — hai cây lúa (rice → ri).',
      'Like り — two rice (ri) stalks.',
    ),
    'ル': KanaMnemonic(
      '🌱',
      'Hai cái rễ cây (root → ru) toả xuống.',
      'Two roots (ru) spreading down.',
    ),
    'レ': KanaMnemonic(
      '✔️',
      'Giống chữ "L" / dấu tích nghiêng — "rê".',
      'Like a slanted "L" or tick — "re".',
    ),
    'ロ': KanaMnemonic(
      '🔲',
      'Ô vuông như chữ 口 (khẩu – cái miệng), con đường (road → ro) quanh hộp.',
      'A box like 口 (mouth) — a road (ro) around a block.',
    ),
    'ワ': KanaMnemonic(
      '🍷',
      'Như わ bẻ vuông — cái ly rượu vang (wine → wa).',
      'A squared わ — a wine (wa) glass.',
    ),
    'ヲ': KanaMnemonic(
      '🏄',
      'Như フ có thêm một gạch ngang — "wô (wo)".',
      'Like フ with an extra line across — "whoa (wo)".',
    ),
    'ン': KanaMnemonic(
      '✔️',
      'Giống ソ nhưng nét dài hất từ DƯỚI LÊN như dấu ✓ — "n".',
      'Like ソ but the long stroke sweeps UP like a ✓ — "n".',
    ),
  };
}
