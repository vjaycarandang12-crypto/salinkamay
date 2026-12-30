import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:salinkamay/utils/language_provider.dart';
import 'package:salinkamay/widgets/sign_guide_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

const Map<String, String> displayNames = {
  'TAPOSNA': 'TAPOS NA',
  'INGATKA': 'INGAT KA',
  'ALAMKO': 'ALAM KO',
  'ANONGGINAGAWAMO': 'ANONG GINAGAWA MO',
  'ANONGPANGALANMO': 'ANONG PANGALAN MO',
  'DALAWANGBUWAN': 'DALAWANG BUWAN',
  'DALAWANGLINGGO': 'DALAWANG LINGGO',
  'DALAWANGTAON': 'DALAWANG TAON',
  'GUSTOMOKUMAIN': 'GUSTO MO KUMAIN',
  'GUTOMAKO': 'GUTOM AKO',
  'HINDIKOALAM': 'HINDI KO ALAM',
  'HINDIKONAIINTINDIHAN': 'HINDI KO NAIINTINDIHAN',
  'ISANGBUWAN': 'ISANG BUWAN',
  'ISANGLINGGO': 'ISANG LINGGO',
  'ISANGTAON': 'ISANG TAON',
  'KAMUSTAKA': 'KAMUSTA KA',
  'MABUTIAKO': 'MABUTI AKO',
  'MABUTINAMAN': 'MABUTI NAMAN',
  'MAGANDANGARAW': 'MAGANDANG ARAW',
  'MAGANDANGGABI': 'MAGANDANG GABI',
  'MAGANDANGHAPON': 'MAGANDANG HAPON',
  'MAGANDANGTANGHALI': 'MAGANDANG TANGHALI',
  'MAHUSAYAKO': 'MAHUSAY AKO',
  'MASAYAAKONGMAKILALAKA': 'MASAYA AKONG MAKILALA KA',
  'NAIINTINDIHANKO': 'NAIINTINDIHAN KO',
  'PASENSYAKANA': 'PASENSYA KA NA',
  'TATLONGBUWAN': 'TATLONG BUWAN',
  'TATLONGTAON': 'TATLONG TAON',
  'UMINOMNANGTUBIG': 'UMINOM NANG TUBIG',
  'UUWINAAKO': 'UUWI NA AKO',
  'BABAE GIRL': 'BABAE (BATA)',
  'BABAE WOMAN': 'BABAE (MATANDA)',
  'LALAKI BOY': 'LALAKI (BATA)',
  'LALAKI MAN': 'LALAKI (MATANDA)',
  'PINSAN FEMALE': 'PINSAN (BABAE)',
  'PINSAN MALE': 'PINSAN (LALAKI)',
  'PAMANGKIN NIECE': 'PAMANGKIN (BABAE)',
  'PAMANGKIN NEPHEW': 'PAMANGKIN (LALAKI)',
  'NABIYUDA WIFE': 'NABIYUDA (BABAE)',
  'NABIYUDA HUSBAND': 'NABIYUDA (LALAKI)',
  'MGAANAK': 'MGA ANAK',
  'SYA': 'SIYA',
  'PLEASE': 'PAKIUSAP',
  'EARTHQUAKE': 'LINDOL',
  'FLOOD': 'BAHA',
  'LANDSLIDE': 'PAGGUHO NG LUPA',
  'TYPHOON': 'BAGYO',
  'VOLCANICERUPTION': 'PAGPUTOK NG BULKAN',
  "ACCIDENT": "AKSIDENTE",
  "AGAIN": "ULIT",
  "ALL": "LAHAT",
  "ALSO": "DIN",
  "AMBULANCE": "AMBULANSIYA",
  "AMBULANCE2": "AMBULANSIYA",
  "ANGRY": "GALIT",
  "APRIL": "ABRIL",
  "AUGUST": "AGOSTO",
  "AUNT": "TITA",
  "BABY": "SANGGOL",
  "BAD": "MASAMA",
  "BATHROOM": "BANYO",
  "BEAUTIFUL": "MAGANDA",
  "BECAUSE": "DAHIL",
  "BIG": "MALAKI",
  "BILLION": "BILYON",
  "BOOK": "LIBRO",
  "BREAD": "TINAPAY",
  "BROTHER": "KAPATID NA LALAKI",
  "BUY": "BUMILI",
  "CHILD": "BATA",
  "CHURCH": "SIMBAHAN",
  "CLASSROOM": "SILID-ARALAN",
  "COME": "HALIKA",
  "CORRECT": "TAMA",
  "COUSIN": "PINSAN",
  "DANGER": "PANGANIB",
  "DAY": "ARAW",
  "DECEMBER": "DISYEMBRE",
  "DIFFERENT": "IBA",
  "DOCTOR": "DOKTOR",
  "DON'TKNOW": "HINDI KO ALAM",
  "DON'TKNOW2": "HINDI KO ALAM",
  "DONE": "TAPOS NA",
  "DRINK": "UMINOM",
  "DRINK2": "UMINOM",
  "EAT": "KUMAIN",
  "EXAM": "PAGSUSULIT",
  "EXCITED": "NASASABIK",
  "EXCUSEME": "MAWALANG-GALANG PO",
  "FAST": "MABILIS",
  "FAST2": "MABILIS",
  "FATHER": "TATAY",
  "FEBRUARY": "PEBRERO",
  "FEVER": "LAGNAT",
  "FIRE": "SUNOG",
  "FORGET": "KALIMUTAN",
  "FRIDAY": "BIYERNES",
  "FRIEND": "KAIBIGAN",
  "GIVE": "IBIGAY",
  "GO": "PUMUNTA",
  "GOOD": "MABUTI",
  "GOODAFTERNOON": "MAGANDANG HAPON",
  "GOODBYE": "PAALAM",
  "GOODEVENING": "MAGANDANG GABI",
  "GRANDFATHER": "LOLO",
  "GRANDMOTHER": "LOLA",
  "HANDSOME": "GUWAPO",
  "HAPPY": "MASAYA",
  "HE": "SIYA",
  "HELLO": "KUMUSTA",
  "HELP": "TULONG",
  "HERE": "DITO",
  "HOME": "BAHAY",
  "HOSPITAL": "OSPITAL",
  "HOW": "PAANO",
  "HOWAREYOU": "KUMUSTA KA",
  "HOWMUCH": "MAGKANO",
  "HOWMUCH.2": "MAGKANO",
  "HOWMUCH2": "MAGKANO",
  "HUNDRED": "DAAN",
  "HUNGRY": "GUTOM",
  "HUNGRY2": "GUTOM",
  "I'MFINE": "MABUTI AKO",
  "IMFINE": "MABUTI AKO",
  "IDON'TUNDERSTAND": "HINDI KO NAIINTINDIHAN",
  "ILOVEYOU": "MAHAL KITA",
  "ILOVEYOU.2": "MAHAL KITA",
  "INEEDHELP": "KAILANGAN KO NG TULONG",
  "JANUARY": "ENERO",
  "JULY": "HULYO",
  "JUNE": "HUNYO",
  "KNOW": "ALAM",
  "LATER": "MAMAYA",
  "LEFT": "KALIWA",
  "LIKE": "GUSTO",
  "LOVE": "PAG-IBIG",
  "MANY": "MARAMI",
  "MARCH": "MARSO",
  "MARKET": "PALENGKE",
  "MAY": "MAYO",
  "MAYBE": "SIGURO",
  "MEDICINE": "GAMOT",
  "MILK": "GATAS",
  "MILLION": "MILYON",
  "MONDAY": "LUNES",
  "MONEY": "PERA",
  "MONTH": "BUWAN",
  "MORE": "PA",
  "MOTHER": "NANAY",
  "MY": "AKING",
  "MYNAMEIS": "ANG PANGALAN KO AY",
  "MYNAMEIS2": "ANG PANGALAN KO AY",
  "NAME": "PANGALAN",
  "NEED": "KAILANGAN",
  "NEVER": "HINDI KAILANMAN",
  "NICETOMEETYOU": "IKINAGAGALAK KITANG MAKILALA",
  "NO": "HINDI",
  "NOTYET": "HINDI PA",
  "NOVEMBER": "NOBYEMBRE",
  "NOW": "NGAYON",
  "NURSE": "NARS",
  "OCTOBER": "OKTUBRE",
  "OKAY": "SIGE",
  "PAIN": "SAKIT",
  "PAPER": "PAPEL",
  "PEN": "BOLPEN",
  "PLEASEREPEAT": "PAKIULIT",
  "PLEASESIGNSLOWLY": "PAKIBAGALAN ANG PAG-SIGN",
  "POLICE": "PULIS",
  "REMEMBER": "TANDAAN",
  "RICE": "KANIN",
  "RIGHT": "KANAN",
  "SAD": "MALUNGKOT",
  "SAME": "PAREHO",
  "SATURDAY": "SABADO",
  "SCARED": "TAKOT",
  "SCHOOL": "PAARALAN",
  "SEPTEMBER": "SETYEMBRE",
  "SHE": "SIYA",
  "SICK": "MAY SAKIT",
  "SISTER": "KAPATID NA BABAE",
  "SISTER2": "KAPATID NA BABAE",
  "SIT": "UMUPO",
  "SLEEP": "MATULOG",
  "SLOW": "MABAGAL",
  "SMALL": "MALIIT",
  "SORRY": "PASENSYA NA",
  "STAND": "TUMAYO",
  "STOP": "TIGIL",
  "STORE": "TINDAHAN",
  "STUDENT": "ESTUDYANTE",
  "SUNDAY": "LINGGO",
  "TEACHER": "GURO",
  "THANKYOU": "SALAMAT",
  "THANKYOU2": "SALAMAT",
  "THERE": "DOON",
  "THEY": "SILA",
  "THINK": "ISIP",
  "THIRSTY": "UHAW",
  "THOUSAND": "LIBO",
  "THURSDAY": "HUWEBES",
  "TIRED": "PAGOD",
  "TODAY": "NGAYONG ARAW",
  "TOMORROW": "BUKAS",
  "TRILLION": "TRILYON",
  "TUESDAY": "MARTES",
  "UNCLE": "TITO",
  "UNDERSTAND": "NAIINTINDIHAN",
  "VERY": "NAPAKA",
  "WAIT": "SANDALI",
  "WANT": "GUSTO",
  "WATER": "TUBIG",
  "WE": "KAMI",
  "WEDNESDAY": "MIYERKULES",
  "WEEK": "LINGGO",
  "WHAT": "ANO",
  "WHAT2": "ANO",
  "WHATISYOURNAME": "ANONG PANGALAN MO",
  "WHEN": "KAILAN",
  "WHERE": "SAAN",
  "WHO": "SINO",
  "WHY": "BAKIT",
  "WITH": "KASAMA",
  "WORK": "TRABAHO",
  "WRONG": "MALI",
  "YEAR": "TAON",
  "YES": "OO",
  "YESTERDAY": "KAHAPON",
  "YOU": "IKAW",
  "YOU'REWELCOME": "WALANG ANUMAN",
  "YOUR": "IYONG",
  "GOODMORNING": "MAGANDANG UMAGA",
  "NONE": "WALA",
  "ALREADY": "NA",
  "ALWAYS": "PALAGI",
  "DONTKNOW": "HINDI ALAM",
  "BACK": "LIKOD",
  "BICYCLE": "BISIKLETA",
  "BUS": "BUS",
  "CAMERA": "KAMERA",
  "CAR": "KOTSE",
  "CHEAP": "MURA",
  "COMPUTER": "KOMPYUTER",
  "DOWN": "BABA",
  "EXPENSIVE": "MAHAL",
  "FAR": "MALAYO",
  "FREE": "LIBRE",
  "FRONT": "HARAP",
  "INSIDE": "LOOB",
  "INTERNET": "INTERNET",
  "JEEPNEY": "JEEPNEY",
  "MOTORCYCLE": "MOTORSIKLO",
  "NEAR": "MALAPIT",
  "OUTSIDE": "LABAS",
  "PAY": "MAGBAYAD",
  "PHONE": "TELEPONO",
  "PRICE": "PRESYO",
  "SELL": "MAGBENTA",
  "TRICYCLE": "TRAYSIKEL",
  "UP": "TAAS",
  "VIDEOCALL": "VIDEO CALL",
  "VIDEO": "VIDEO",
  "I-ME": "AKO", // the pronoun; plain "I" is the letter
  "IDONTUNDERSTAND": "HINDI KO NAIINTINDIHAN",
  "YOUREWELCOME": "WALANG ANUMAN",
  "AIRPLANE": "EROPLANO",
  "AIRPLANE2": "EROPLANO",
  "BOAT": "BANGKA",
  "HOT": "MAINIT",
  "RAINY": "MAULAN",
  "SUNNY": "MAARAW",
  "FAR2": "MALAYO",
  "PAY2": "MAGBAYAD",
  "TYPHOON2": "BAGYO",
  "ARM": "BRASO",
  "BIRD": "IBON",
  "BLACK": "ITIM",
  "BLUE": "ASUL",
  "BROWN": "KAYUMANGGI",
  "CARABAO": "KALABAW",
  "CARPENTER": "KARPINTERO",
  "CAT": "PUSA",
  "CHICKEN": "MANOK",
  "COOK": "KUSINERO",
  "COLD": "MALAMIG",
  "COW": "BAKA",
  "DOG": "ASO",
  "DRESS": "BESTIDA",
  "DRIVER": "DRAYBER",
  "EARS": "TAINGA",
  "EYES": "MATA",
  "FARMER": "MAGSASAKA",
  "FISHERMAN": "MANGINGISDA",
  "FISH": "ISDA",
  "FOOT": "PAA",
  "GREEN": "BERDE",
  "HAIR": "BUHOK",
  "HAND": "KAMAY",
  "HAT": "SUMBRERO",
  "HEAD": "ULO",
  "INTERPRETER": "INTERPRETER",
  "LEG": "BINTI",
  "MOUTH": "BIBIG",
  "NOSE": "ILONG",
  "ORANGE": "KAHEL",
  "PANTS": "PANTALON",
  "PINK": "ROSAS",
  "RED": "PULA",
  "SHOES": "SAPATOS",
  "SLIPPER": "TSINELAS",
  "STOMACH": "TIYAN",
  "TEETH": "NGIPIN",
  "TSHIRT": "T-SHIRT",
  "UNIFORM": "UNIPORME",
  "VENDOR": "TINDERO",
  "VIOLET": "LILA",
  "WHITE": "PUTI",
  "YELLOW": "DILAW",
};

// Video names like "HELLO 2 A" show as "KUMUSTA" (both variants share one list row).
String displayLabel(String l) =>
    displayNames[l] ?? displayNames[_nameKey(l)] ?? signVariantBase(l);

// English name of a sign: "HELLO 2 A" -> "HELLO", "LIMA" -> "FIVE".
String englishLabel(String l) {
  final n = _numberValue(l);
  if (n != null && n >= 0 && int.tryParse(l.trim()) == null &&
      !englishNames.containsKey(_nameKey(l))) {
    return _englishNumber(n);
  }
  return englishNames[l] ?? englishNames[_nameKey(l)] ?? signVariantBase(l);
}

// "NOT YET" -> "NOTYET", "THANK YOU 2 A" -> "THANKYOU", as in the name maps.
String _nameKey(String l) => signVariantBase(l).replaceAll(' ', '');

// English meaning of each word sign, used when the app language is English.
const Map<String, String> englishNames = {
  'ABO': 'GRAY', 'AGAHAN': 'BREAKFAST', 'ALAMKO': 'I KNOW', 'ALIN': 'WHICH',
  'DAAN': 'HUNDRED', 'LIBO': 'THOUSAND', 'MILYON': 'MILLION',
  'BILYON': 'BILLION', 'TRILYON': 'TRILLION',
  'ANAK': 'CHILD', 'ANO': 'WHAT', 'ANONGGINAGAWAMO': 'WHAT ARE YOU DOING',
  'ANONGPANGALANMO': 'WHAT IS YOUR NAME', 'ARAW': 'DAY', 'ASUL': 'BLUE',
  'ATE': 'OLDER SISTER', 'BAGYO': 'TYPHOON', 'BAKA': 'MAYBE', 'BAKIT': 'WHY',
  'BASAHIN': 'READ', 'BERDE': 'GREEN', 'BUHAWI': 'TORNADO', 'BUWAN': 'MONTH',
  'DALAWANGBUWAN': 'TWO MONTHS', 'DALAWANGLINGGO': 'TWO WEEKS',
  'DALAWANGTAON': 'TWO YEARS', 'DILAW': 'YELLOW', 'GINTO': 'GOLD',
  'GURO': 'TEACHER', 'GUSTOMOKUMAIN': 'DO YOU WANT TO EAT',
  'GUTOMAKO': 'I AM HUNGRY', 'HAPUNAN': 'DINNER', 'HINDI': 'NO',
  'HINDIKOALAM': 'I DO NOT KNOW', 'HINDIKONAIINTINDIHAN': 'I DO NOT UNDERSTAND',
  'HIWALAY': 'SEPARATED', 'ILAN': 'HOW MANY', 'INGATKA': 'TAKE CARE',
  'INUMIN': 'DRINK', 'ISANGBUWAN': 'ONE MONTH', 'ISANGLINGGO': 'ONE WEEK',
  'ISANGTAON': 'ONE YEAR', 'ITIM': 'BLACK', 'KAHEL': 'ORANGE', 'KAILAN': 'WHEN',
  'KAMUSTA': 'HELLO', 'KAMUSTAKA': 'HOW ARE YOU', 'KANIN': 'RICE',
  'KANINONG': 'WHOSE', 'KASAL': 'MARRIED', 'KAYUMANGGI': 'BROWN',
  'KOMPYUTER': 'COMPUTER', 'KUMAIN': 'EAT', 'KUYA': 'OLDER BROTHER',
  'LEKTYUR': 'LECTURE', 'LIBRO': 'BOOK', 'LINGGO': 'WEEK', 'LOLA': 'GRANDMOTHER',
  'LOLO': 'GRANDFATHER', 'MABUTIAKO': 'I AM FINE', 'MABUTINAMAN': 'I AM GOOD',
  'MAGANDANG UMAGA': 'GOOD MORNING', 'MAGANDANGARAW': 'GOOD DAY',
  'MAGANDANGGABI': 'GOOD EVENING', 'MAGANDANGHAPON': 'GOOD AFTERNOON',
  'MAGANDANGTANGHALI': 'GOOD NOON', 'MAGKANO': 'HOW MUCH', 'MAGULANG': 'PARENTS',
  'MAHUSAYAKO': 'I AM DOING WELL', 'MAMA': 'MOM',
  'MASAYAAKONGMAKILALAKA': 'NICE TO MEET YOU', 'MGAANAK': 'CHILDREN',
  'MORENA': 'BROWN-SKINNED', 'NAIINTINDIHANKO': 'I UNDERSTAND', 'NUMERO': 'NUMBER',
  'OO': 'YES', 'OPO': 'YES', 'PAANO': 'HOW', 'PAARALAN': 'SCHOOL',
  'PAMILYA': 'FAMILY', 'PAPA': 'DAD', 'PASENSYAKANA': 'SORRY', 'PULA': 'RED',
  'PUTI': 'WHITE', 'ROSAS': 'PINK', 'SAAN': 'WHERE', 'SALAMAT': 'THANK YOU',
  'SINO': 'WHO', 'TANGHALIAN': 'LUNCH', 'TAO': 'PERSON', 'TAON': 'YEAR',
  'TAPOSNA': 'DONE', 'TATLONGBUWAN': 'THREE MONTHS', 'TATLONGTAON': 'THREE YEARS',
  'TURO': 'TEACH', 'UBE': 'PURPLE', 'ULAN': 'RAIN', 'ULAP': 'CLOUD',
  'UMINOMNANGTUBIG': 'DRINK WATER', 'UUWINAAKO': 'I AM GOING HOME',
  'AKO': 'I', 'IKAW': 'YOU', 'SYA': 'HE/SHE', 'TAYO': 'WE', 'KAMI': 'WE',
  'SILA': 'THEY', 'KAYO': 'YOU ALL', 'GOODMORNING': 'GOOD MORNING',
  'PLEASE': 'PLEASE',
  'EARTHQUAKE': 'EARTHQUAKE', 'FLOOD': 'FLOOD', 'LANDSLIDE': 'LANDSLIDE',
  'TYPHOON': 'TYPHOON', 'VOLCANICERUPTION': 'VOLCANIC ERUPTION',
  'SIYA': 'HE/SHE', 'MGA ANAK': 'CHILDREN', 'NANAY': 'MOTHER', 'TATAY': 'FATHER',
  'AMA-AMA': 'STEPFATHER', 'MADRASTA': 'STEPMOTHER', 'ANAK NA BABAE': 'DAUGHTER',
  'ANAK NA LALAKI': 'SON', 'APO NA BABAE': 'GRANDDAUGHTER',
  'APO NA LALAKI': 'GRANDSON', 'BAYAW': 'BROTHER-IN-LAW', 'HIPAG': 'SISTER-IN-LAW',
  'GINANG': 'MRS.', 'GINOO': 'MR.', 'HIWALAYAN': 'DIVORCE',
  'KAMAG-ANAK': 'RELATIVE', 'KAPATID NA LALAKI': 'BROTHER',
  'KAPATID SA LABAS': 'HALF-SIBLING', 'MAGPATIBAY': 'ADOPT',
  'MAY ASAWA': 'HAS A SPOUSE', 'WALANG ASAWA': 'SINGLE', 'NAKASAL': 'WEDDED',
  'NABIYUDA HUSBAND': 'WIDOWER', 'NABIYUDA WIFE': 'WIDOW',
  'PAMANGKIN NEPHEW': 'NEPHEW', 'PAMANGKIN NIECE': 'NIECE',
  'PANGANGANAK': 'CHILDBIRTH', 'PINSAN FEMALE': 'COUSIN (FEMALE)',
  'PINSAN MALE': 'COUSIN (MALE)', 'SANGGOL': 'BABY', 'TIYA': 'AUNT',
  'TIYUHIN': 'UNCLE', 'ULILA': 'ORPHAN', 'BABAE GIRL': 'GIRL',
  'BABAE WOMAN': 'WOMAN', 'LALAKI BOY': 'BOY', 'LALAKI MAN': 'MAN',
  'ZERO': 'ZERO',
  "ACCIDENT": "ACCIDENT",
  "AGAIN": "AGAIN",
  "ALL": "ALL",
  "ALSO": "ALSO",
  "AMBULANCE": "AMBULANCE",
  "AMBULANCE2": "AMBULANCE",
  "ANGRY": "ANGRY",
  "APRIL": "APRIL",
  "AUGUST": "AUGUST",
  "AUNT": "AUNT",
  "BABY": "BABY",
  "BAD": "BAD",
  "BATHROOM": "BATHROOM",
  "BEAUTIFUL": "BEAUTIFUL",
  "BECAUSE": "BECAUSE",
  "BIG": "BIG",
  "BILLION": "BILLION",
  "BOOK": "BOOK",
  "BREAD": "BREAD",
  "BROTHER": "BROTHER",
  "BUY": "BUY",
  "CHILD": "CHILD",
  "CHURCH": "CHURCH",
  "CLASSROOM": "CLASSROOM",
  "COME": "COME",
  "CORRECT": "CORRECT",
  "COUSIN": "COUSIN",
  "DANGER": "DANGER",
  "DAY": "DAY",
  "DECEMBER": "DECEMBER",
  "DIFFERENT": "DIFFERENT",
  "DOCTOR": "DOCTOR",
  "DON'TKNOW": "DON'T KNOW",
  "DON'TKNOW2": "DON'T KNOW",
  "DONE": "DONE",
  "DRINK": "DRINK",
  "DRINK2": "DRINK",
  "EAT": "EAT",
  "EXAM": "EXAM",
  "EXCITED": "EXCITED",
  "EXCUSEME": "EXCUSE ME",
  "FAST": "FAST",
  "FAST2": "FAST",
  "FATHER": "FATHER",
  "FEBRUARY": "FEBRUARY",
  "FEVER": "FEVER",
  "FIRE": "FIRE",
  "FORGET": "FORGET",
  "FRIDAY": "FRIDAY",
  "FRIEND": "FRIEND",
  "GIVE": "GIVE",
  "GO": "GO",
  "GOOD": "GOOD",
  "GOODAFTERNOON": "GOOD AFTERNOON",
  "GOODBYE": "GOODBYE",
  "GOODEVENING": "GOOD EVENING",
  "GRANDFATHER": "GRANDFATHER",
  "GRANDMOTHER": "GRANDMOTHER",
  "HANDSOME": "HANDSOME",
  "HAPPY": "HAPPY",
  "HE": "HE",
  "HELLO": "HELLO",
  "HELP": "HELP",
  "HERE": "HERE",
  "HOME": "HOME",
  "HOSPITAL": "HOSPITAL",
  "HOW": "HOW",
  "HOWAREYOU": "HOW ARE YOU",
  "HOWMUCH": "HOW MUCH",
  "HOWMUCH.2": "HOW MUCH",
  "HOWMUCH2": "HOW MUCH",
  "HUNDRED": "HUNDRED",
  "HUNGRY": "HUNGRY",
  "HUNGRY2": "HUNGRY",
  "I'MFINE": "I'M FINE",
  "IMFINE": "I'M FINE",
  "IDON'TUNDERSTAND": "I DON'T UNDERSTAND",
  "ILOVEYOU": "I LOVE YOU",
  "ILOVEYOU.2": "I LOVE YOU",
  "INEEDHELP": "I NEED HELP",
  "JANUARY": "JANUARY",
  "JULY": "JULY",
  "JUNE": "JUNE",
  "KNOW": "KNOW",
  "LATER": "LATER",
  "LEFT": "LEFT",
  "LIKE": "LIKE",
  "LOVE": "LOVE",
  "MANY": "MANY",
  "MARCH": "MARCH",
  "MARKET": "MARKET",
  "MAY": "MAY",
  "MAYBE": "MAYBE",
  "MEDICINE": "MEDICINE",
  "MILK": "MILK",
  "MILLION": "MILLION",
  "MONDAY": "MONDAY",
  "MONEY": "MONEY",
  "MONTH": "MONTH",
  "MORE": "MORE",
  "MOTHER": "MOTHER",
  "MY": "MY",
  "MYNAMEIS": "MY NAME IS",
  "MYNAMEIS2": "MY NAME IS",
  "NAME": "NAME",
  "NEED": "NEED",
  "NEVER": "NEVER",
  "NICETOMEETYOU": "NICE TO MEET YOU",
  "NO": "NO",
  "NOTYET": "NOT YET",
  "NOVEMBER": "NOVEMBER",
  "NOW": "NOW",
  "NURSE": "NURSE",
  "OCTOBER": "OCTOBER",
  "OKAY": "OKAY",
  "PAIN": "PAIN",
  "PAPER": "PAPER",
  "PEN": "PEN",
  "PLEASEREPEAT": "PLEASE REPEAT",
  "PLEASESIGNSLOWLY": "PLEASE SIGN SLOWLY",
  "POLICE": "POLICE",
  "REMEMBER": "REMEMBER",
  "RICE": "RICE",
  "RIGHT": "RIGHT",
  "SAD": "SAD",
  "SAME": "SAME",
  "SATURDAY": "SATURDAY",
  "SCARED": "SCARED",
  "SCHOOL": "SCHOOL",
  "SEPTEMBER": "SEPTEMBER",
  "SHE": "SHE",
  "SICK": "SICK",
  "SISTER": "SISTER",
  "SISTER2": "SISTER",
  "SIT": "SIT",
  "SLEEP": "SLEEP",
  "SLOW": "SLOW",
  "SMALL": "SMALL",
  "SORRY": "SORRY",
  "STAND": "STAND",
  "STOP": "STOP",
  "STORE": "STORE",
  "STUDENT": "STUDENT",
  "SUNDAY": "SUNDAY",
  "TEACHER": "TEACHER",
  "THANKYOU": "THANK YOU",
  "THANKYOU2": "THANK YOU",
  "THERE": "THERE",
  "THEY": "THEY",
  "THINK": "THINK",
  "THIRSTY": "THIRSTY",
  "THOUSAND": "THOUSAND",
  "THURSDAY": "THURSDAY",
  "TIRED": "TIRED",
  "TODAY": "TODAY",
  "TOMORROW": "TOMORROW",
  "TRILLION": "TRILLION",
  "TUESDAY": "TUESDAY",
  "UNCLE": "UNCLE",
  "UNDERSTAND": "UNDERSTAND",
  "VERY": "VERY",
  "WAIT": "WAIT",
  "WANT": "WANT",
  "WATER": "WATER",
  "WE": "WE",
  "WEDNESDAY": "WEDNESDAY",
  "WEEK": "WEEK",
  "WHAT": "WHAT",
  "WHAT2": "WHAT",
  "WHATISYOURNAME": "WHAT IS YOUR NAME",
  "WHEN": "WHEN",
  "WHERE": "WHERE",
  "WHO": "WHO",
  "WHY": "WHY",
  "WITH": "WITH",
  "WORK": "WORK",
  "WRONG": "WRONG",
  "YEAR": "YEAR",
  "YES": "YES",
  "YESTERDAY": "YESTERDAY",
  "YOU": "YOU",
  "YOU'REWELCOME": "YOU'RE WELCOME",
  "YOUR": "YOUR",
  "NONE": "NONE",
  "ALREADY": "ALREADY",
  "ALWAYS": "ALWAYS",
  "DONTKNOW": "DON'T KNOW",
  "BACK": "BACK",
  "BICYCLE": "BICYCLE",
  "BUS": "BUS",
  "CAMERA": "CAMERA",
  "CAR": "CAR",
  "CHEAP": "CHEAP",
  "COMPUTER": "COMPUTER",
  "DOWN": "DOWN",
  "EXPENSIVE": "EXPENSIVE",
  "FAR": "FAR",
  "FREE": "FREE",
  "FRONT": "FRONT",
  "INSIDE": "INSIDE",
  "INTERNET": "INTERNET",
  "JEEPNEY": "JEEPNEY",
  "MOTORCYCLE": "MOTORCYCLE",
  "NEAR": "NEAR",
  "OUTSIDE": "OUTSIDE",
  "PAY": "PAY",
  "PHONE": "PHONE",
  "PRICE": "PRICE",
  "SELL": "SELL",
  "TRICYCLE": "TRICYCLE",
  "UP": "UP",
  "VIDEOCALL": "VIDEO CALL",
  "VIDEO": "VIDEO",
  "I-ME": "I", // the pronoun; plain "I" is the letter
  "IDONTUNDERSTAND": "I DON'T UNDERSTAND",
  "YOUREWELCOME": "YOU'RE WELCOME",
  "AIRPLANE": "AIRPLANE",
  "AIRPLANE2": "AIRPLANE",
  "BOAT": "BOAT",
  "HOT": "HOT",
  "RAINY": "RAINY",
  "SUNNY": "SUNNY",
  "FAR2": "FAR",
  "PAY2": "PAY",
  "TYPHOON2": "TYPHOON",
  "ARM": "ARM",
  "BIRD": "BIRD",
  "BLACK": "BLACK",
  "BLUE": "BLUE",
  "BROWN": "BROWN",
  "CARABAO": "CARABAO",
  "CARPENTER": "CARPENTER",
  "CAT": "CAT",
  "CHICKEN": "CHICKEN",
  "COOK": "COOK",
  "COLD": "COLD",
  "COW": "COW",
  "DOG": "DOG",
  "DRESS": "DRESS",
  "DRIVER": "DRIVER",
  "EARS": "EARS",
  "EYES": "EYES",
  "FARMER": "FARMER",
  "FISHERMAN": "FISHERMAN",
  "FISH": "FISH",
  "FOOT": "FOOT",
  "GREEN": "GREEN",
  "HAIR": "HAIR",
  "HAND": "HAND",
  "HAT": "HAT",
  "HEAD": "HEAD",
  "INTERPRETER": "INTERPRETER",
  "LEG": "LEG",
  "MOUTH": "MOUTH",
  "NOSE": "NOSE",
  "ORANGE": "ORANGE",
  "PANTS": "PANTS",
  "PINK": "PINK",
  "RED": "RED",
  "SHOES": "SHOES",
  "SLIPPER": "SLIPPER",
  "STOMACH": "STOMACH",
  "TEETH": "TEETH",
  "TSHIRT": "T-SHIRT",
  "UNIFORM": "UNIFORM",
  "VENDOR": "VENDOR",
  "VIOLET": "VIOLET",
  "WHITE": "WHITE",
  "YELLOW": "YELLOW",
};

// common: checklist order (most-used signs first), numbers in counting order.
enum _SortMode { common, az }

// Sign list folders, in the order of the FSL sign checklist.
// [English title, Tagalog title, raw labels]. Words not listed go to Common Words.
const List<(String, String, Set<String>)> _wordCategories = [
  ('Greetings', 'Mga Pagbati', {
    'HELLO', 'GOODMORNING', 'GOODAFTERNOON', 'GOODEVENING', 'GOODBYE',
    'HOWAREYOU', 'NICETOMEETYOU',
    'KAMUSTA', 'KAMUSTAKA', 'MAGANDANG UMAGA', 'MAGANDANGARAW',
    'MAGANDANGGABI', 'MAGANDANGHAPON', 'MAGANDANGTANGHALI',
    'MASAYAAKONGMAKILALAKA',
  }),
  ('Common Words', 'Mga Karaniwang Salita', {}),
  ('Common Phrases', 'Mga Karaniwang Parirala', {
    'WHATISYOURNAME', 'MYNAMEIS', 'MYNAMEIS2', "IDON'TUNDERSTAND",
    'PLEASEREPEAT', "YOU'REWELCOME", 'ILOVEYOU', 'ILOVEYOU.2', 'INEEDHELP',
    'PLEASESIGNSLOWLY', "I'MFINE", 'IMFINE',
    'ANONGPANGALANMO', 'INGATKA', 'MABUTIAKO', 'MABUTINAMAN',
    'HINDIKONAIINTINDIHAN', 'GUSTOMOKUMAIN', 'GUTOMAKO', 'MAHUSAYAKO',
    'UUWINAAKO', 'ANONGGINAGAWAMO', 'UMINOMNANGTUBIG',
  }),
  ('Questions', 'Mga Tanong', {
    'WHO', 'WHAT', 'WHAT2', 'WHERE', 'WHEN', 'WHY', 'HOW', 'HOWMUCH',
    'HOWMUCH2', 'HOWMUCH.2',
    'SINO', 'ANO', 'SAAN', 'KAILAN', 'BAKIT', 'PAANO', 'MAGKANO', 'ALIN',
    'ILAN', 'KANINONG',
  }),
  ('Emergency Words', 'Mga Salita sa Emergency', {
    'FIRE', 'POLICE', 'AMBULANCE', 'AMBULANCE2', 'DANGER', 'ACCIDENT',
    'EARTHQUAKE', 'FLOOD', 'LANDSLIDE', 'VOLCANICERUPTION', 'BUHAWI',
  }),
  ('Pronouns', 'Mga Panghalip', {
    'I-ME', 'YOU', 'HE', 'SHE', 'WE', 'THEY', 'MY', 'YOUR',
    'AKO', 'IKAW', 'SIYA', 'SYA', 'TAYO', 'KAMI', 'SILA', 'KAYO',
  }),
  ('Common Actions', 'Mga Karaniwang Kilos', {
    'GO', 'COME', 'STOP', 'WAIT', 'SIT', 'STAND', 'GIVE', 'KNOW', 'WORK',
    'SLEEP', 'BUY', 'REMEMBER', 'FORGET', 'THINK',
    'KUMAIN', 'INUMIN', 'BASAHIN', 'TURO',
  }),
  ('Feelings', 'Mga Damdamin', {
    'HAPPY', 'SAD', 'ANGRY', 'TIRED', 'SCARED', 'EXCITED', 'LOVE',
  }),
  ('Family Words', 'Mga Salita sa Pamilya', {
    'MOTHER', 'FATHER', 'BROTHER', 'SISTER', 'SISTER2', 'GRANDMOTHER',
    'GRANDFATHER', 'CHILD', 'BABY', 'COUSIN', 'UNCLE', 'AUNT',
    'AMA-AMA', 'ANAK NA BABAE', 'ANAK NA LALAKI', 'ANAK', 'APO NA BABAE',
    'APO NA LALAKI', 'ATE', 'BAYAW', 'GINANG', 'GINOO', 'HIPAG', 'HIWALAY',
    'HIWALAYAN', 'KAMAG-ANAK', 'KAPATID NA LALAKI', 'KAPATID SA LABAS',
    'KASAL', 'KUYA', 'LOLA', 'LOLO', 'MADRASTA', 'MAGPATIBAY', 'MAY ASAWA',
    'MGA ANAK', 'MGAANAK', 'NABIYUDA HUSBAND', 'NABIYUDA WIFE', 'NAKASAL',
    'NANAY', 'PAMANGKIN NEPHEW', 'PAMANGKIN NIECE', 'PAMILYA', 'PANGANGANAK',
    'PINSAN FEMALE', 'PINSAN MALE', 'SANGGOL', 'TATAY', 'TIYA', 'TIYUHIN',
    'ULILA', 'WALANG ASAWA', 'MAGULANG', 'MAMA', 'PAPA', 'BABAE GIRL',
    'BABAE WOMAN', 'LALAKI BOY', 'LALAKI MAN',
  }),
  ('Health', 'Kalusugan', {
    'SICK', 'PAIN', 'FEVER', 'MEDICINE', 'DOCTOR', 'NURSE', 'HOSPITAL',
  }),
  ('Food and Drinks', 'Pagkain at Inumin', {
    'EAT', 'DRINK', 'DRINK2', 'WATER', 'RICE', 'BREAD', 'MILK', 'HUNGRY',
    'HUNGRY2', 'THIRSTY',
    'KANIN', 'AGAHAN', 'TANGHALIAN', 'HAPUNAN',
  }),
  ('Places', 'Mga Lugar', {'HOME', 'MARKET', 'CHURCH', 'BATHROOM', 'STORE'}),
  ('School-Related Words', 'Mga Salita sa Paaralan', {
    'SCHOOL', 'TEACHER', 'STUDENT', 'BOOK', 'PAPER', 'PEN', 'CLASSROOM',
    'EXAM',
    'GURO', 'PAARALAN', 'LIBRO', 'LEKTYUR', 'NUMERO',
  }),
  ('Time and Dates', 'Oras at Petsa', {
    'MONDAY', 'TUESDAY', 'WEDNESDAY', 'THURSDAY', 'FRIDAY', 'SATURDAY',
    'SUNDAY', 'JANUARY', 'FEBRUARY', 'MARCH', 'APRIL', 'MAY', 'JUNE', 'JULY',
    'AUGUST', 'SEPTEMBER', 'OCTOBER', 'NOVEMBER', 'DECEMBER', 'DAY', 'WEEK',
    'MONTH', 'YEAR', 'TODAY', 'TOMORROW', 'YESTERDAY',
    'ARAW', 'LINGGO', 'BUWAN', 'TAON', 'ISANGBUWAN', 'ISANGLINGGO',
    'ISANGTAON', 'DALAWANGBUWAN', 'DALAWANGLINGGO', 'DALAWANGTAON',
    'TATLONGBUWAN', 'TATLONGTAON',
  }),
  ('Describing Words', 'Mga Salitang Naglalarawan', {
    'BEAUTIFUL', 'HANDSOME', 'GOOD', 'BAD', 'BIG', 'SMALL', 'FAST', 'FAST2',
    'SLOW', 'MORENA',
  }),
  ('Directions', 'Mga Direksyon', {
    'LEFT', 'RIGHT', 'UP', 'DOWN', 'FRONT', 'BACK', 'NEAR', 'FAR', 'INSIDE',
    'OUTSIDE',
  }),
  ('Money and Shopping', 'Pera at Pamimili', {
    'PAY', 'SELL', 'PRICE', 'CHEAP', 'EXPENSIVE', 'PESO', 'FREE',
  }),
  ('Technology', 'Teknolohiya', {
    'PHONE', 'INTERNET', 'WIFI', 'WI-FI', 'COMPUTER', 'CAMERA', 'VIDEO',
    'MESSAGE', 'VIDEOCALL', 'KOMPYUTER',
  }),
  ('Transportation', 'Transportasyon', {
    'TRICYCLE', 'JEEPNEY', 'BUS', 'CAR', 'MOTORCYCLE', 'BICYCLE', 'BOAT',
    'AIRPLANE',
  }),
  ('Weather', 'Panahon', {
    'SUNNY', 'RAINY', 'TYPHOON', 'HOT', 'COLD', 'BAGYO', 'ULAN', 'ULAP',
  }),
  ('Colors', 'Mga Kulay', {
    'RED', 'BLUE', 'YELLOW', 'GREEN', 'BLACK', 'WHITE', 'ORANGE', 'PINK',
    'BROWN', 'VIOLET',
    'PULA', 'ASUL', 'DILAW', 'BERDE', 'ITIM', 'PUTI', 'KAHEL', 'ROSAS',
    'KAYUMANGGI', 'UBE', 'ABO', 'GINTO',
  }),
  ('Body Parts', 'Mga Bahagi ng Katawan', {
    'HEAD', 'HAIR', 'EYES', 'EARS', 'NOSE', 'MOUTH', 'TEETH', 'HAND', 'ARM',
    'LEG', 'FOOT', 'STOMACH',
  }),
  ('Clothes', 'Mga Damit', {
    'SHIRT', 'TSHIRT', 'PANTS', 'DRESS', 'SHOES', 'SLIPPERS', 'SLIPPER', 'HAT', 'UNIFORM',
  }),
  ('Animals', 'Mga Hayop', {
    'DOG', 'CAT', 'CHICKEN', 'BIRD', 'PIG', 'COW', 'FISH', 'CARABAO',
  }),
  ('Jobs', 'Mga Trabaho', {
    'FARMER', 'FISHERMAN', 'DRIVER', 'COOK', 'CARPENTER', 'VENDOR',
    'INTERPRETER',
  }),
];

// Emergency signs: shown with a red warning in Camera Translator
const Set<String> emergencyWords = {
  'FIRE', 'POLICE', 'AMBULANCE', 'AMBULANCE2', 'DANGER', 'ACCIDENT',
  'HELP', 'INEEDHELP',
  'BAGYO', 'BUHAWI', 'EARTHQUAKE', 'FLOOD', 'LANDSLIDE', 'TYPHOON', 'TYPHOON2', 'VOLCANICERUPTION',
};

// Tagalog number labels (video names) -> numeric value.
final Map<String, int> _tagalogNumbers = () {
  const ones = [
    'ZERO',
    'ISA',
    'DALAWA',
    'TATLO',
    'APAT',
    'LIMA',
    'ANIM',
    'PITO',
    'WALO',
    'SIYAM',
  ];
  const teens = [
    'SAMPU',
    'LABING-ISA',
    'LABINDALAWA',
    'LABINTATLO',
    'LABING-APAT',
    'LABINLIMA',
    'LABING-ANIM',
    'LABIMPITO',
    'LABINGWALO',
    'LABINSIYAM',
  ];
  const tens = [
    '',
    '',
    'DALAWAMPU',
    'TATLUMPU',
    'APATNAPU',
    'LIMAMPU',
    'ANIMNAPU',
    'PITUMPU',
    'WALUMPU',
    'SIYAMNAPU',
  ];
  final m = <String, int>{};
  for (int i = 0; i < 10; i++) {
    m[ones[i]] = i;
    m[teens[i]] = 10 + i;
  }
  for (int t = 2; t < 10; t++) {
    m[tens[t]] = t * 10;
    for (int o = 1; o < 10; o++) {
      m["${tens[t]}'T ${ones[o]}"] = t * 10 + o;
    }
  }
  m['SANDAAN'] = 100;
  m['SANLIBO'] = 1000;
  m['ISANG MILYON'] = 1000000;
  m['ISANG BILYON'] = 1000000000;
  m['ISANG TRILYON'] = 1000000000000;
  m['DAAN'] = 100;
  m['LIBO'] = 1000;
  m['MILYON'] = 1000000;
  m['BILYON'] = 1000000000;
  m['TRILYON'] = 1000000000000;
  return m;
}();

int? _numberValue(String raw) {
  final display = displayLabel(raw).trim();
  return int.tryParse(display) ??
      int.tryParse(raw.trim()) ??
      _tagalogNumbers[display.toUpperCase().replaceAll('’', "'")];
}

// English words for a number, e.g. 25 -> TWENTY-FIVE, 1000 -> ONE THOUSAND.
String _englishNumber(int n) {
  const ones = [
    'ZERO', 'ONE', 'TWO', 'THREE', 'FOUR', 'FIVE', 'SIX', 'SEVEN', 'EIGHT',
    'NINE', 'TEN', 'ELEVEN', 'TWELVE', 'THIRTEEN', 'FOURTEEN', 'FIFTEEN',
    'SIXTEEN', 'SEVENTEEN', 'EIGHTEEN', 'NINETEEN',
  ];
  const tens = [
    '', '', 'TWENTY', 'THIRTY', 'FORTY', 'FIFTY', 'SIXTY', 'SEVENTY',
    'EIGHTY', 'NINETY',
  ];
  if (n < 20) return ones[n];
  if (n < 100) return tens[n ~/ 10] + (n % 10 == 0 ? '' : '-${ones[n % 10]}');
  const units = [
    [1000000000000, 'TRILLION'],
    [1000000000, 'BILLION'],
    [1000000, 'MILLION'],
    [1000, 'THOUSAND'],
    [100, 'HUNDRED'],
  ];
  for (final u in units) {
    final size = u[0] as int;
    if (n >= size) {
      final rest = n % size;
      return '${_englishNumber(n ~/ size)} ${u[1]}${rest == 0 ? '' : ' ${_englishNumber(rest)}'}';
    }
  }
  return '$n';
}

// Badge text: numeral for numbers, "#" for million and up, else first letter.
String _badgeText(String raw, String display) {
  final n = _numberValue(raw);
  if (n != null) return n >= 100 ? '#' : '$n';
  return display.length == 1 ? display : display.substring(0, 1);
}

String _getCategory(String raw) {
  final display = displayLabel(raw).trim();
  if (_numberValue(raw) != null) return 'Numbers';
  if (display.length == 1) return 'Fingerspelling';
  final key = _categoryKey(raw);
  for (final c in _wordCategories) {
    if (c.$3.any((w) => _categoryKey(w) == key)) return c.$1;
  }
  return 'Common Words';
}

// Same key for "GOOD MORNING", "GOODMORNING", "HELLO 2 A", "DON'TKNOW2",
// "DONT KNOW A": drops variant tags, spaces and punctuation.
// Position of a sign in its checklist category (lower = more common).
final Map<String, int> _commonRankCache = {};
int _commonRank(String raw) =>
    _commonRankCache.putIfAbsent(raw, () => _findCommonRank(raw));

int _findCommonRank(String raw) {
  final key = _categoryKey(raw);
  final en = _categoryKey(englishLabel(raw));
  for (final c in _wordCategories) {
    var i = 0;
    for (final w in c.$3) {
      final k = _categoryKey(w);
      if (k == key || k == en) return i;
      i++;
    }
  }
  return 1 << 20;
}

// Static (held still) signs: letters except J, Z, Ñ, and numbers 1–9.
// Everything else is a motion sign.
bool _isStaticSign(String raw) {
  final n = _numberValue(raw);
  if (n != null) return n >= 1 && n <= 9;
  final l = raw.trim().toUpperCase();
  return l.length == 1 && RegExp(r'^[A-Z]$').hasMatch(l) && l != 'J' && l != 'Z';
}

String _categoryKey(String raw) => raw
    .trim()
    .toUpperCase()
    .replaceAll(RegExp(r'(\s+\d+)?(\s+[AB])?$'), '')
    .replaceAll(RegExp(r"[\s'’.\-]"), '')
    .replaceAll(RegExp(r'\d+$'), '');

class _SignGroupSection {
  final String title;
  final List<String> items;
  _SignGroupSection(this.title, this.items);
}

String _groupTitle(BuildContext context, String title) {
  if (title == 'Numbers') return context.tr('Numbers', 'Mga Numero');
  for (final c in _wordCategories) {
    if (c.$1 == title) return context.tr(c.$1, c.$2);
  }
  return title;
}

// Row at the top of an opened category that goes back to the category list.
class _BackRow {
  final String title;
  _BackRow(this.title);
}

class SignsSheet extends StatefulWidget {
  final List<String> labels;
  final SharedPreferences prefs;
  final List<String>? manifestOrderLabels;
  // Plays a sign in Text to FSL; null hides the play buttons.
  final ValueChanged<String>? onPlay;
  // False keeps the list open after play (Camera Translator popup video).
  final bool closeOnPlay;

  const SignsSheet({
    super.key,
    required this.labels,
    required this.prefs,
    this.manifestOrderLabels,
    this.onPlay,
    this.closeOnPlay = true,
  });

  @override
  State<SignsSheet> createState() => _SignsSheetState();
}

class _SignsSheetState extends State<SignsSheet> {
  final TextEditingController _search = TextEditingController();
  _SortMode _sort = _SortMode.common;
  // null = all signs, true = static only, false = motion only.
  bool? _staticOnly;
  String _query = '';
  // Category opened from the category list; null = show the categories only.
  String? _openCategory;
  // Upper-case names of signs that still have a video in assets/videos/.
  // Guide and play buttons are hidden for signs whose video was deleted.
  Set<String> _withVideo = {};

  @override
  void initState() {
    super.initState();
    AssetManifest.loadFromAssetBundle(rootBundle)
        .then((m) {
          final names = <String>{};
          for (final p in m.listAssets()) {
            if (!p.startsWith('assets/videos/')) continue;
            final f = p.split('/').last;
            final dot = f.lastIndexOf('.');
            names.add((dot == -1 ? f : f.substring(0, dot)).toUpperCase());
          }
          if (mounted) {
            setState(() {
              _withVideo = names;
              _videoCache.clear();
            });
          }
        })
        .catchError((_) {});
    _search.addListener(() {
      setState(() => _query = _search.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _play(String raw) {
    if (widget.closeOnPlay) Navigator.pop(context);
    widget.onPlay!(raw);
  }

  final Map<String, String?> _videoCache = {};

  // Video name for a list label: the label itself in Text to FSL; in Camera
  // Translator the model label ("THANKYOU", "WHERE", "5") matched by name,
  // Tagalog name or Tagalog number word.
  String? _videoFor(String raw) => _videoCache.putIfAbsent(raw, () {
        final up = raw.toUpperCase();
        if (_withVideo.contains(up)) return raw;
        final n = _numberValue(raw);
        final names = <String>[
          up,
          englishLabel(raw).toUpperCase(),
          displayLabel(raw).toUpperCase(),
          if (n != null)
            ..._tagalogNumbers.entries
                .where((e) => e.value == n && !e.key.contains(' '))
                .map((e) => e.key),
        ];
        for (final name in names) {
          for (final v in _withVideo) {
            if (!signVideoMatches(v, name)) continue;
            // Skip a video whose own meaning differs (COW -> BAKA = MAYBE).
            final key = _nameKey(v);
            if (n == null &&
                englishNames.containsKey(key) &&
                englishNames[key] != englishLabel(raw)) {
              continue;
            }
            return v;
          }
        }
        return null;
      });

  void _showGuide(String raw, String display) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SignGuideSheet(
        label: raw,
        display: display,
        onPlay: widget.onPlay == null ? null : () => _play(raw),
        onPlayLabel: widget.onPlay == null ? null : _play,
      ),
    );
  }

  // How many videos this sign has (HELLO 2 A + HELLO 2 B = 2).
  int _variantCount(String raw) =>
      _withVideo.where((n) => signVideoMatches(n, raw)).length;

  // Name shown in the list: English meaning when the app is in English.
  // A sign with two variant videos gets "(2)".
  String _shown(String raw) {
    final name = context.tr(englishLabel(raw), displayLabel(raw));
    return _variantCount(raw) > 1 ? '$name (2)' : name;
  }

  List<String> get _filtered {
    final all = _query.isEmpty
        ? List<String>.from(widget.labels)
        : widget.labels
              .where(
                (l) =>
                    displayLabel(l).toLowerCase().contains(_query) ||
                    englishLabel(l).toLowerCase().contains(_query) ||
                    _shown(l).toLowerCase().contains(_query) ||
                    l.toLowerCase().contains(_query),
              )
              .toList();
    if (_staticOnly != null) {
      all.retainWhere((l) => _isStaticSign(l) == _staticOnly);
    }
    // A sign with variants (HELLO 2 A / HELLO 2 B, DRINK / DRINK2) is listed once.
    String key(String l) {
      final k = _categoryKey(l);
      return k.isEmpty ? l : k; // plain numbers like "12" have no key
    }

    final first = <String, String>{};
    for (final l in all) {
      final k = key(l);
      if (first[k] == null || l.compareTo(first[k]!) < 0) first[k] = l;
    }
    return all.where((l) => first[key(l)] == l).toList();
  }

  List<_SignGroupSection> _getGroupedSections(List<String> labels) {
    final order = [
      'Fingerspelling',
      'Numbers',
      for (final c in _wordCategories) c.$1,
    ];
    final groups = {for (final t in order) t: <String>[]};
    for (final l in labels) {
      groups[_getCategory(l)]!.add(l);
    }

    void sortList(List<String> list, {bool isNumber = false}) {
      if (_sort == _SortMode.az) {
        if (isNumber) {
          list.sort((a, b) {
            final na = _numberValue(a) ?? 0;
            final nb = _numberValue(b) ?? 0;
            return na.compareTo(nb);
          });
        } else {
          list.sort(
            (a, b) => _shown(a).toUpperCase().compareTo(_shown(b).toUpperCase()),
          );
        }
      } else if (_sort == _SortMode.common) {
        if (isNumber) {
          list.sort((a, b) => (_numberValue(a) ?? 0).compareTo(_numberValue(b) ?? 0));
        } else {
          list.sort((a, b) {
            final c = _commonRank(a).compareTo(_commonRank(b));
            return c != 0
                ? c
                : _shown(a).toUpperCase().compareTo(_shown(b).toUpperCase());
          });
        }
      }
    }

    final result = <_SignGroupSection>[];
    for (final t in order) {
      final list = groups[t]!;
      if (list.isEmpty) continue;
      sortList(list, isNumber: t == 'Numbers');
      result.add(_SignGroupSection(t, list));
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final filteredLabels = _filtered;
    final sections = _getGroupedSections(filteredLabels);

    // No search: show only the categories, or the signs of the opened one.
    // Searching lists the matching signs of every category.
    final List<dynamic> listElements = [];
    if (_query.isEmpty && _openCategory == null) {
      listElements.addAll(sections);
    } else {
      final shown = _query.isEmpty
          ? sections.where((s) => s.title == _openCategory)
          : sections;
      if (_query.isEmpty) listElements.add(_BackRow(_openCategory!));
      for (final sec in shown) {
        if (_query.isNotEmpty) listElements.add(sec.title);
        for (final raw in sec.items) {
          listElements.add({'raw': raw, 'display': _shown(raw)});
        }
      }
    }

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      snap: true,
      snapSizes: const [0.5, 0.75, 0.95],
      builder: (_, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFF0F172A),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
              // ── drag handle ──
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 14),

              // ── header ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${context.tr('Total signs', 'Kabuuang sign')}: ${filteredLabels.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white54),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // ── search field ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: _search,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: context.tr('Search signs…', 'Maghanap ng sign…'),
                    hintStyle: const TextStyle(color: Colors.white38),
                    prefixIcon: const Icon(Icons.search, color: Colors.white38),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(
                              Icons.clear,
                              color: Colors.white38,
                            ),
                            onPressed: () => _search.clear(),
                          )
                        : null,
                    filled: true,
                    fillColor: const Color(0xFF1E293B),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // ── sort chips ──
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    _SortChip(
                      label: context.tr('Common', 'Karaniwan'),
                      selected: _sort == _SortMode.common,
                      onTap: () => setState(() => _sort = _SortMode.common),
                    ),
                    const SizedBox(width: 8),
                    _SortChip(
                      label: 'A–Z',
                      selected: _sort == _SortMode.az,
                      onTap: () => setState(() => _sort = _SortMode.az),
                    ),
                    // Static / Motion: show only that kind; tap again for all.
                    Container(
                      width: 1,
                      height: 22,
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      color: Colors.white24,
                    ),
                    _SortChip(
                      label: 'Static',
                      selected: _staticOnly == true,
                      onTap: () => setState(
                        () => _staticOnly = _staticOnly == true ? null : true,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _SortChip(
                      label: 'Motion',
                      selected: _staticOnly == false,
                      onTap: () => setState(
                        () => _staticOnly = _staticOnly == false ? null : false,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              const Divider(color: Colors.white12, height: 1),

              // ── list ──
              Expanded(
                child: listElements.isEmpty
                    ? Center(
                        child: Text(
                          context.tr(
                            'No signs found',
                            'Walang nahanap na sign',
                          ),
                          style: const TextStyle(color: Colors.white38),
                        ),
                      )
                    : ListView.builder(
                        controller: scrollController,
                        padding: const EdgeInsets.symmetric(
                          vertical: 6,
                          horizontal: 12,
                        ),
                        itemCount: listElements.length,
                        itemBuilder: (_, i) {
                          final element = listElements[i];
                          if (element is _SignGroupSection) {
                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              leading: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1E3A8A),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.folder_rounded,
                                  color: Colors.white,
                                ),
                              ),
                              title: Text(
                                _groupTitle(context, element.title),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                ),
                              ),
                              subtitle: Text(
                                '${element.items.length} ${context.tr('signs', 'sign')}',
                                style: const TextStyle(
                                  color: Colors.white38,
                                  fontSize: 12,
                                ),
                              ),
                              trailing: const Icon(
                                Icons.chevron_right,
                                color: Colors.white54,
                              ),
                              onTap: () =>
                                  setState(() => _openCategory = element.title),
                            );
                          }
                          if (element is _BackRow) {
                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 0,
                              ),
                              leading: const Icon(
                                Icons.arrow_back,
                                color: Color(0xFF3B82F6),
                              ),
                              title: Text(
                                _groupTitle(context, element.title),
                                style: const TextStyle(
                                  color: Color(0xFF3B82F6),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              onTap: () => setState(() => _openCategory = null),
                            );
                          }
                          if (element is String) {
                            return Padding(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                              child: Text(
                                element,
                                style: const TextStyle(
                                  color: Color(0xFF3B82F6),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            );
                          }

                          final itemMap = element as Map;
                          final raw = itemMap['raw'] as String;
                          final display = itemMap['display'] as String;
                          // Guide/play only in Text to FSL (onPlay set).
                          final video =
                              widget.onPlay == null ? null : _videoFor(raw);
                          final hasVideo = video != null;
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 2,
                            ),
                            leading: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: const Color(0xFF1E3A8A),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              padding: const EdgeInsets.all(4),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  _badgeText(raw, display),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ),
                            title: Text(
                              display,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                                fontSize: 15,
                              ),
                            ),
                            trailing: !hasVideo
                                ? null
                                : Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: context.tr(
                                          'How to sign',
                                          'Paano i-sign',
                                        ),
                                        icon: const Icon(
                                          Icons.menu_book_rounded,
                                          color: Color(0xFF60A5FA),
                                        ),
                                        onPressed: () =>
                                            _showGuide(video, display),
                                      ),
                                      if (widget.onPlay != null &&
                                          _variantCount(video) == 1)
                                        IconButton(
                                          tooltip: context.tr('Play', 'I-play'),
                                          icon: const Icon(
                                            Icons.play_circle_fill_rounded,
                                            color: Color(0xFF2B6BFF),
                                            size: 30,
                                          ),
                                          onPressed: () => _play(video),
                                        ),
                                    ],
                                  ),
                            onTap: hasVideo
                                ? () => _showGuide(video, display)
                                : null,
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SortChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SortChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF2B6BFF) : const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? const Color(0xFF2B6BFF) : Colors.white12,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : Colors.white54,
            fontWeight: selected ? FontWeight.bold : FontWeight.normal,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}
