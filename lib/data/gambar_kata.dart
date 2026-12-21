import 'bab2.dart';
import 'bab3.dart';
import 'kandungan.dart';

/// Gambar benda bagi perkataan dalam permainan (kunci: ejaan Rumi).
const gambarBenda = <String, String>{
  'pulau': '🏝️',
  'kerbau': '🐃',
  'surau': '🕌',
  'limau': '🍋',
  'sungai': '🏞️',
  'pantai': '🏖️',
  'kedai': '🏪',
  'pisau': '🔪',
  'buah': '🍎',
  'mutiara': '🦪',
  'laut': '🌊',
  'paus': '🐋',
  'kail': '🎣',
  'duit': '💵',
  'buku-buku': '📚',
  'kupu-kupu': '🦋',
  'kura-kura': '🐢',
  'rumah-rumah': '🏘️',
  'gula-gula': '🍬',
  'bunga-bunga': '💐',
  'daun-daun': '🍃',
  'burger': '🍔',
  'bas': '🚌',
  'bot': '🚤',
  'beg': '🎒',
  'bank': '🏦',
  'teksi': '🚕',
  'tiket': '🎫',
  'radio': '📻',
  'salad': '🥗',
  'sandwic': '🥪',
  'sosej': '🌭',
  'surat': '✉️',
  'komputer': '🖥️',
  'kompas': '🧭',
  'kerusi': '🪑',
  'kek': '🎂',
  'van': '🚐',
  'gol': '🥅',
  'pen': '🖊️',
  'kalendar': '📅',
  'meteor': '☄️',
  'pos': '📮',
  'penyapu': '🧹',
  'kem': '🏕️',
  'pakaian': '👕',
  'waktu': '⏰',
  'bom': '💣',
  'fail': '📁',
  'haji': '🕋',
  'restoran': '🍽️',
  'jari-jari': '🖐️',
  'masakan': '🍲',
  'perawat': '👩‍⚕️',
  'cas': '🔌',
};

/// Gambar perbuatan atau keadaan.
const gambarPerbuatan = <String, String>{
  'berlari': '🏃',
  'tertidur': '😴',
  'dibaca': '📖',
  'ditulis': '✍️',
  'menjahit': '🧵',
  'meminum': '🥤',
  'doa': '🤲',
  'kuat': '💪',
  'diam': '🤫',
  'baik': '👍',
  'warnai': '🎨',
  'kehujanan': '☔',
};

/// Emoji bagi satu perkataan, atau null jika tiada gambar yang sesuai.
String? gambarKata(String rumi) => gambarBenda[rumi] ?? gambarPerbuatan[rumi];

/// Semua perkataan unik Bab 1–3 yang boleh dieja huruf demi huruf, ikut abjad
/// Rumi. Kata ganda bersempang (cth. برجالن-جالن) tidak disertakan.
final List<Perkataan> senaraiEja = () {
  final unik = <String, Perkataan>{};
  for (final p in [...senaraiPeringkat, ...senaraiPeringkatBab2, ...senaraiPeringkatBab3]) {
    for (final k in p.kata) {
      if (!k.jawi.contains('-')) unik.putIfAbsent(k.rumi, () => k);
    }
  }
  return unik.values.toList()..sort((a, b) => a.rumi.toLowerCase().compareTo(b.rumi.toLowerCase()));
}();

/// Perkataan yang ada gambar, untuk mod Teka Gambar.
final List<Perkataan> senaraiBergambar = [
  for (final k in senaraiEja)
    if (gambarKata(k.rumi) != null) k,
];
