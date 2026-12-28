// i18n.dart — Telugu / English.
// The English text itself is the key:  Text('Save'.tr).  English needs no list (a missing key shows the English text).
// To translate more: add  'English text': 'తెలుగు',  to the list below.
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The chosen language: 'te' or 'en'. Screens that show the language choice watch this.
final RxString langCode = 'te'.obs;

Future<Locale> loadLanguage() async {
  final p = await SharedPreferences.getInstance();
  langCode.value = (p.getString('lang') ?? 'te') == 'en' ? 'en' : 'te';
  return langCode.value == 'en'
      ? const Locale('en', 'US')
      : const Locale('te', 'IN');
}

Future<void> setLanguage(String code) async {
  final p = await SharedPreferences.getInstance();
  await p.setString('lang', code);
  Get.updateLocale(
      code == 'en' ? const Locale('en', 'US') : const Locale('te', 'IN'));
  langCode.value = code;
  // Make every screen that is open draw its words again in the new language (this is what was missing before).
  await Future<void>.delayed(const Duration(milliseconds: 40));
  void mark(Element e) {
    e.markNeedsBuild();
    e.visitChildren(mark);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(mark);
}

class AppTranslations extends Translations {
  @override
  Map<String, Map<String, String>> get keys => {'en_US': {}, 'te_IN': _te};
}

const Map<String, String> _te = {
  // --- login / general ---
  'Farmer manager': 'రైతుల నిర్వహణ',
  'Username': 'యూజర్ నేమ్',
  'Password': 'పాస్‌వర్డ్',
  'Login': 'లాగిన్',
  'Logout': 'లాగ్ అవుట్',
  'Enter your username and password': 'యూజర్ నేమ్, పాస్‌వర్డ్ వ్రాయండి',
  'Ask your supervisor if you forgot the password.':
      'పాస్‌వర్డ్ మర్చిపోతే మీ సూపర్వైజర్‌ని అడగండి.',
  'Change password': 'పాస్‌వర్డ్ మార్చండి',
  'Old password': 'పాత పాస్‌వర్డ్',
  'New password (6 or more letters)':
      'కొత్త పాస్‌వర్డ్ (6 లేదా ఎక్కువ అక్షరాలు)',
  'Password (6 or more letters)': 'పాస్‌వర్డ్ (6 లేదా ఎక్కువ అక్షరాలు)',
  'Password changed': 'పాస్‌వర్డ్ మారింది',
  'Save': 'సేవ్ చేయండి',
  'Saved': 'సేవ్ అయింది',
  'Cancel': 'రద్దు',
  'Yes': 'అవును',
  'No': 'కాదు',
  'All': 'అన్నీ',
  'Done': 'పూర్తయినవి',
  'Waiting': 'వేచి ఉన్నవి',
  'First create it in Structure, then choose it here':
      'ముందు “నిర్మాణం”లో దీన్ని సృష్టించి, తర్వాత ఇక్కడ ఎంచుకోండి',
  'Required': 'తప్పనిసరి',
  'Try again': 'మళ్ళీ ప్రయత్నించండి',
  'Please wait...': 'దయచేసి వేచి ఉండండి...',
  'Please check the red fields': 'ఎరుపు రంగు గడులను చూడండి',
  'Show more': 'ఇంకా చూపించు',
  'farmers': 'రైతులు',
  'villages': 'గ్రామాలు',
  'Namaste': 'నమస్తే',
  // --- roles / levels ---
  'Super Admin': 'సూపర్ అడ్మిన్',
  'Unit head': 'యూనిట్ హెడ్',
  'BCC head': 'బీసీసీ హెడ్',
  'PC': 'పీసీ',
  'Unit': 'యూనిట్',
  'BCC': 'బీసీసీ',
  'Village': 'గ్రామం',
  'Role': 'పాత్ర',
  'All units': 'అన్ని యూనిట్లు',
  'Unit / BCC / Village': 'యూనిట్ / బీసీసీ / గ్రామం',
  // --- tabs ---
  'Home': 'హోమ్',
  'Dashboard': 'డాష్‌బోర్డ్',
  'Approvals': 'ఆమోదాలు',
  'Farmers': 'రైతులు',
  'Requests': 'అభ్యర్థనలు',
  'Structure': 'నిర్మాణం',
  'Team': 'సిబ్బంది',
  // --- dashboard ---
  'All farmers': 'మొత్తం రైతులు',
  'Active (giving milk)': 'యాక్టివ్ (పాలు పోస్తున్నారు)',
  'Inactive (not giving)': 'ఇన్‌యాక్టివ్ (పోయడం లేదు)',
  'Active': 'యాక్టివ్',
  'Inactive': 'ఇన్‌యాక్టివ్',
  'Dropout': 'మానేసినవారు',
  'Dropouts': 'మానేసినవారు',
  'Transferred': 'మారినవారు',
  'Transfers': 'మార్పులు',
  'New farmers': 'కొత్త రైతులు',
  'Year report': 'సంవత్సర నివేదిక',
  'requests are waiting for approval': 'అభ్యర్థనలు ఆమోదం కోసం వేచి ఉన్నాయి',
  'By unit': 'యూనిట్ వారీగా',
  'By BCC (sub unit)': 'బీసీసీ (ఉప యూనిట్) వారీగా',
  'By village': 'గ్రామం వారీగా',
  'By PC': 'పీసీ వారీగా',
  'Download Excel': 'ఎక్సెల్ డౌన్‌లోడ్',
  'Add new farmer': 'కొత్త రైతును చేర్చండి',
  'My farmers': 'నా రైతులు',
  // --- farmers list ---
  'Search name, PD number or mobile': 'పేరు, PD నంబర్ లేదా మొబైల్ వెతకండి',
  'No farmers found': 'రైతులు కనబడలేదు',
  'Waiting for approval': 'ఆమోదం కోసం వేచి ఉంది',
  // --- farmer form ---
  'Edit farmer': 'రైతు వివరాలు మార్చండి',
  'Farmer': 'రైతు',
  'Farmer name': 'రైతు పేరు',
  'Name': 'పేరు',
  'Age': 'వయస్సు',
  'Date of birth': 'పుట్టిన తేదీ',
  'Mobile': 'మొబైల్',
  'Mobile number': 'మొబైల్ నంబర్',
  'Aadhaar': 'ఆధార్',
  'Aadhaar number': 'ఆధార్ నంబర్',
  'Address': 'చిరునామా',
  'Wife / Husband': 'భార్య / భర్త',
  'Children': 'పిల్లలు',
  'Child': 'బిడ్డ',
  'Is he giving milk?': 'పాలు పోస్తున్నారా?',
  'ID card': 'గుర్తింపు కార్డు',
  'Relation': 'సంబంధం',
  'Child name': 'బిడ్డ పేరు',
  'Add child': 'బిడ్డను చేర్చండి',
  'Family photo': 'కుటుంబ ఫోటో',
  'Take photo': 'ఫోటో తీయండి',
  'Choose photo': 'ఫోటో ఎంచుకోండి',
  'Save and make PD number': 'సేవ్ చేసి PD నంబర్ తయారుచేయండి',
  'Save changes': 'మార్పులు సేవ్ చేయండి',
  'PD number': 'PD నంబర్',
  'cannot be changed': 'మార్చలేరు',
  'Aadhaar must be 12 digits': 'ఆధార్ 12 అంకెలు ఉండాలి',
  'Mobile must be 10 digits': 'మొబైల్ 10 అంకెలు ఉండాలి',
  'Photo is too big. Please take it again.': 'ఫోటో చాలా పెద్దది. మళ్ళీ తీయండి.',
  'Could not open the camera or gallery': 'కెమెరా లేదా గ్యాలరీ తెరవలేకపోయాం',
  // --- farmer detail ---
  'Sukhibhava Card · Visakha Dairy': 'సుఖీభవ కార్డు · విశాఖ డైరీ',
  'Download card (PDF)': 'కార్డు డౌన్‌లోడ్ (PDF)',
  'What do you want to do?': 'ఏమి చేయాలనుకుంటున్నారు?',
  'Edit details': 'వివరాలు మార్చండి',
  'Move to another PC': 'మరో పీసీకి మార్చండి',
  'Stop (Dropout)': 'ఆపేస్తున్నారు (డ్రాపౌట్)',
  'Bring back': 'తిరిగి చేర్చండి',
  'Details': 'వివరాలు',
  'Family': 'కుటుంబం',
  'Joined': 'చేరిన తేదీ',
  'Reason': 'కారణం',
  'Give milk: Active': 'పాలు పోస్తున్నారు: యాక్టివ్',
  'Not giving milk: Inactive': 'పాలు పోయడం లేదు: ఇన్‌యాక్టివ్',
  'Mark this farmer ACTIVE (he is giving milk)?':
      'ఈ రైతును యాక్టివ్ చేయాలా? (పాలు పోస్తున్నారు)',
  'Mark this farmer INACTIVE (he is not giving milk now)?':
      'ఈ రైతును ఇన్‌యాక్టివ్ చేయాలా? (ఇప్పుడు పాలు పోయడం లేదు)',
  'Make this farmer active again?': 'ఈ రైతును మళ్ళీ యాక్టివ్ చేయాలా?',
  'Why is he stopping?': 'ఎందుకు ఆపేస్తున్నారు?',
  'Write the reason': 'కారణం వ్రాయండి',
  'Send to BCC head': 'బీసీసీ హెడ్‌కు పంపండి',
  'Request sent to the BCC head': 'అభ్యర్థన బీసీసీ హెడ్‌కు వెళ్ళింది',
  'Move to which PC?': 'ఏ పీసీకి మార్చాలి?',
  'There is no other PC in this village':
      'ఈ గ్రామంలో వేరే పీసీ లేరు',
  'A request is waiting for the BCC head. You can change things after he decides.':
      'బీసీసీ హెడ్ నిర్ణయం కోసం అభ్యర్థన వేచి ఉంది. ఆయన నిర్ణయించిన తర్వాత మార్చవచ్చు.',
  'Dropout request waiting': 'మానేసే అభ్యర్థన వేచి ఉంది',
  'Transfer request waiting': 'మార్పు అభ్యర్థన వేచి ఉంది',
  'Low milk price': 'పాల ధర తక్కువ',
  'Selling to another dairy': 'వేరే డైరీకి అమ్ముతున్నారు',
  'No cattle now': 'ఇప్పుడు పశువులు లేవు',
  'Health problem': 'ఆరోగ్య సమస్య',
  'Moved to another place': 'వేరే ప్రాంతానికి వెళ్ళారు',
  'Passed away': 'మరణించారు',
  'Other reason': 'ఇతర కారణం',
  // --- requests ---
  'Dropout request': 'మానేసే అభ్యర్థన',
  'Transfer request': 'పీసీ మార్పు అభ్యర్థన',
  'Approve': 'ఆమోదించు',
  'Reject': 'తిరస్కరించు',
  'Approve this request?': 'ఈ అభ్యర్థనను ఆమోదించాలా?',
  'Reject this request?': 'ఈ అభ్యర్థనను తిరస్కరించాలా?',
  'Approved': 'ఆమోదించారు',
  'Rejected': 'తిరస్కరించారు',
  'Cancelled': 'రద్దయింది',
  'Cancel request': 'అభ్యర్థన రద్దు చేయి',
  'Cancel this request?': 'ఈ అభ్యర్థనను రద్దు చేయాలా?',
  'Asked by': 'అడిగినవారు',
  'No requests are waiting': 'ఏ అభ్యర్థనలూ వేచి లేవు',
  'Nothing here yet': 'ఇక్కడ ఇంకా ఏమీ లేదు',
  // --- structure ---
  'Add unit': 'యూనిట్ చేర్చండి',
  'Edit unit': 'యూనిట్ మార్చండి',
  'Add BCC': 'బీసీసీ చేర్చండి',
  'Add BCC (sub unit)': 'బీసీసీ (ఉప యూనిట్) చేర్చండి',
  'Edit BCC': 'బీసీసీ మార్చండి',
  'Add village': 'గ్రామం చేర్చండి',
  'Edit village': 'గ్రామం మార్చండి',
  'Name (English)': 'పేరు (ఇంగ్లీష్)',
  'Name (Telugu)': 'పేరు (తెలుగు)',
  'Code (numbers only)': 'కోడ్ (అంకెలు మాత్రమే)',
  'Nothing added yet': 'ఇంకా ఏమీ చేర్చలేదు',
  'Change the code?': 'కోడ్ మార్చాలా?',
  'All farmer PD numbers below this will change to the new code. Cards that were already printed will show the old number. Continue?':
      'దీని కింద ఉన్న రైతుల PD నంబర్లన్నీ కొత్త కోడ్‌తో మారతాయి. ఇప్పటికే ప్రింట్ చేసిన కార్డులపై పాత నంబర్ ఉంటుంది. కొనసాగించాలా?',
  "Every unit, BCC and village has a code. A farmer's PD number is made from them:  PD + unit code + BCC code + village code + farmer number.":
      'ప్రతి యూనిట్, బీసీసీ, గ్రామానికి ఒక కోడ్ ఉంటుంది. రైతు PD నంబర్ ఇలా తయారవుతుంది: PD + యూనిట్ కోడ్ + బీసీసీ కోడ్ + గ్రామం కోడ్ + రైతు నంబర్.',
  'farmer numbers were changed': 'రైతుల నంబర్లు మారాయి',
  // --- team ---
  'Add login': 'లాగిన్ చేర్చండి',
  'No logins yet': 'ఇంకా లాగిన్లు లేవు',
  'Login created': 'లాగిన్ తయారైంది',
  'Set new password': 'కొత్త పాస్‌వర్డ్ పెట్టండి',
  'Stop this login': 'ఈ లాగిన్ ఆపండి',
  'Login active': 'లాగిన్ పనిచేస్తోంది',
  'Login stopped': 'లాగిన్ ఆపివేయబడింది',
  'Stop': 'ఆపండి',
  'This person will not be able to log in until you start it again. Continue?':
      'మీరు మళ్లీ ప్రారంభించే వరకు ఈ వ్యక్తి లాగిన్ కాలేరు. కొనసాగించాలా?',
  'Start this login': 'ఈ లాగిన్ మళ్ళీ మొదలుపెట్టండి',
  'Stopped': 'ఆపేశారు',
  'Hand over all farmers': 'రైతులందరినీ అప్పగించండి',
  'Give all farmers to:': 'రైతులందరినీ ఎవరికి ఇవ్వాలి?',
  'All farmers of this PC will move to the PC you chose. Continue?':
      'ఈ పీసీ రైతులందరూ మీరు ఎంచుకున్న పీసీకి మారతారు. కొనసాగించాలా?',
  'farmers moved': 'రైతులు మారారు',
  'small letters and numbers': 'చిన్న అక్షరాలు, అంకెలు',
  // --- server / network messages ---
  'Please login again': 'దయచేసి మళ్ళీ లాగిన్ అవండి',
  'Wrong username or password': 'యూజర్ నేమ్ లేదా పాస్‌వర్డ్ తప్పు',
  'Too many wrong tries. Please wait 15 minutes.':
      'చాలాసార్లు తప్పు వ్రాశారు. 15 నిమిషాలు ఆగండి.',
  'You are not allowed to do this': 'మీకు దీనికి అనుమతి లేదు',
  'Farmer not found': 'రైతు కనబడలేదు',
  'Cannot reach the server. Check the internet and try again.':
      'సర్వర్ అందడం లేదు. ఇంటర్నెట్ చూసి మళ్ళీ ప్రయత్నించండి.',
  'Cannot reach the server. Wait a minute (it may be waking up) and try again.':
      'సర్వర్ అందడం లేదు. ఒక నిమిషం ఆగి మళ్ళీ ప్రయత్నించండి.',
  'Could not load. Please try again.': 'లోడ్ కాలేదు. మళ్ళీ ప్రయత్నించండి.',
  'Something went wrong. Please try again.':
      'ఏదో తప్పు జరిగింది. మళ్ళీ ప్రయత్నించండి.',
  'This username is already taken': 'ఈ యూజర్ నేమ్ ఇప్పటికే ఉంది',
  'Old password is wrong': 'పాత పాస్‌వర్డ్ తప్పు',
  'Password must be at least 6 characters':
      'పాస్‌వర్డ్ కనీసం 6 అక్షరాలు ఉండాలి',
  'New password must be at least 6 characters':
      'కొత్త పాస్‌వర్డ్ కనీసం 6 అక్షరాలు ఉండాలి',
  'A request for this farmer is already waiting':
      'ఈ రైతుకు అభ్యర్థన ఇప్పటికే వేచి ఉంది',
  'Please write the reason': 'కారణం వ్రాయండి',
  'Choose a reason': 'కారణం ఎంచుకోండి',
  'Choose another PC of the same village':
      'ఇదే గ్రామంలోని మరో పీసీను ఎంచుకోండి',
  'This request was already decided': 'ఈ అభ్యర్థనపై ఇప్పటికే నిర్ణయం అయింది',
  'Farmer name is required': 'రైతు పేరు తప్పనిసరి',
  'Name is required': 'పేరు తప్పనిసరి',
  'Aadhaar number is required': 'ఆధార్ నంబర్ తప్పనిసరి',
  'Aadhaar number must be 12 digits': 'ఆధార్ నంబర్ 12 అంకెలు ఉండాలి',
  'Mobile number must be 10 digits': 'మొబైల్ నంబర్ 10 అంకెలు ఉండాలి',
  'This unit code is already used': 'ఈ యూనిట్ కోడ్ ఇప్పటికే వాడారు',
  'This BCC code is already used in this unit':
      'ఈ బీసీసీ కోడ్ ఈ యూనిట్‌లో ఇప్పటికే వాడారు',
  'This village code is already used in this BCC':
      'ఈ గ్రామం కోడ్ ఈ బీసీసీలో ఇప్పటికే వాడారు',
  'This value is already used': 'ఈ విలువ ఇప్పటికే వాడారు',
  'A village can have at most 3 PCs':
      'ఒక గ్రామంలో గరిష్టంగా 3 పీసీలు ఉండవచ్చు',
  'This PC still has farmers. Move them to another PC first (Hand over).':
      'ఈ పీసీకి ఇంకా రైతులు ఉన్నారు. ముందు వారిని వేరే పీసీకి అప్పగించండి.',
  'Server is busy. Please press Save again.':
      'సర్వర్ బిజీగా ఉంది. మళ్ళీ సేవ్ నొక్కండి.',
  'Only the PC who owns this farmer can do this':
      'ఈ రైతు పీసీ మాత్రమే దీన్ని చేయగలరు',
  'Only a PC can add farmers':
      'పీసీ మాత్రమే రైతులను చేర్చగలరు',
  'This farmer is a dropout. Ask the BCC head to bring him back first.':
      'ఈ రైతు మానేశారు. ముందు బీసీసీ హెడ్‌ను తిరిగి చేర్చమని అడగండి.',
  'Add employee': 'ఉద్యోగిని చేర్చండి',
  'Add PC': 'పీసీని చేర్చండి',
  'Search name, username or mobile': 'పేరు, యూజర్‌నేమ్ లేదా మొబైల్ వెతకండి',
  'Unit heads': 'యూనిట్ హెడ్‌లు',
  'BCC heads': 'బీసీసీ హెడ్‌లు',
  'PCs': 'పీసీలు',
  'Step 1 of 2': 'దశ 1 / 2',
  'Who is this person?': 'ఈ వ్యక్తి ఎవరు?',
  'Where does he work?': 'ఎక్కడ పని చేస్తారు?',
  'Looks after one unit: all its BCCs, villages and farmers':
      'ఒక యూనిట్‌ను చూసుకుంటారు: దాని బీసీసీలు, గ్రామాలు, రైతులు అందరినీ',
  'Looks after one BCC: approves transfers and dropouts':
      'ఒక బీసీసీని చూసుకుంటారు: బదిలీలు, మానివేతలను ఆమోదిస్తారు',
  'Works in one village: adds farmers and marks milk':
      'ఒక గ్రామంలో పని చేస్తారు: రైతులను చేర్చి, పాలు పోస్తున్నారో గుర్తిస్తారు',
  'Dropout and transfer requests from the PCs.':
      'పీసీల నుండి వచ్చిన మానివేత, బదిలీ అభ్యర్థనలు.',
  'Your dropout and transfer requests to the BCC head.':
      'బీసీసీ హెడ్‌కు మీరు పంపిన మానివేత, బదిలీ అభ్యర్థనలు.',
  'Approved and rejected requests will be listed here.':
      'ఆమోదించిన, తిరస్కరించిన అభ్యర్థనలు ఇక్కడ కనిపిస్తాయి.',
  'When a PC asks to stop a farmer or move him to another PC, it shows here.':
      'పీసీ ఒక రైతును ఆపమని లేదా వేరే పీసీకి మార్చమని అడిగితే, అది ఇక్కడ కనిపిస్తుంది.',
  'Clear': 'తీసివేయండి',
  'TOTAL': 'మొత్తం',
  'Month by month': 'నెల వారీగా',
  'Sukhibhava Card': 'సుఖీభవ కార్డు',
  'Every milk farmer gets a Sukhibhava card with his family photo and PD number.':
      'ప్రతి పాల రైతుకు కుటుంబ ఫోటో, పీడీ నంబర్‌తో సుఖీభవ కార్డు.',
  'Use the username and password your supervisor gave you.':
      'మీ సూపర్‌వైజర్ ఇచ్చిన యూజర్‌నేమ్, పాస్‌వర్డ్ వాడండి.',
  'Show password': 'పాస్‌వర్డ్ చూపించు',
  'Hide password': 'పాస్‌వర్డ్ దాచు',
  'Fit the photo in the card': 'ఫోటోను కార్డులో సరిపెట్టండి',
  'Move and zoom the photo so the whole family and the slate are inside the frame. Only what is inside the frame is printed on the card.':
      'కుటుంబం మొత్తం, పలక ఫ్రేమ్ లోపల ఉండేలా ఫోటోను జరిపి, పెద్దది చేయండి. ఫ్రేమ్ లోపల ఉన్నది మాత్రమే కార్డుపై ముద్రించబడుతుంది.',
  'Rotate': 'తిప్పండి',
  'Use photo': 'ఈ ఫోటో వాడండి',
  'Could not cut the photo. Please try again.':
      'ఫోటోను కత్తిరించలేకపోయాం. మళ్లీ ప్రయత్నించండి.',
  'After the photo, you can move and zoom it to fit the card.':
      'ఫోటో తీసిన తర్వాత, కార్డుకు సరిపోయేలా జరిపి పెద్దది చేయవచ్చు.',
  'Take again': 'మళ్లీ తీయండి',
  'Choose another': 'వేరేది ఎంచుకోండి',
  'Create login': 'లాగిన్ సృష్టించండి',
  'Person': 'వ్యక్తి',
  'Save password': 'పాస్‌వర్డ్ సేవ్ చేయండి',
  'Tell this username and password to the person. They can change the password later.': 'ఈ యూజర్‌నేమ్, పాస్‌వర్డ్‌ను ఆ వ్యక్తికి చెప్పండి. తర్వాత వారు పాస్‌వర్డ్ మార్చుకోవచ్చు.',
  'The BCC head will approve or reject this.': 'బీసీసీ హెడ్ దీన్ని ఆమోదిస్తారు లేదా తిరస్కరిస్తారు.',
  'Checking your login...': 'మీ లాగిన్ చూస్తున్నాం...',
  'Press back again to close the app': 'యాప్ మూసివేయడానికి మళ్లీ వెనక్కి నొక్కండి',
  'Nothing found': 'ఏమీ దొరకలేదు',
  'BCCs': 'బీసీసీలు',
  'BCCs (sub units)': 'బీసీసీలు (ఉప యూనిట్లు)',
  'Code': 'కోడ్',
  'Edit': 'మార్చండి',
  'Employee': 'ఉద్యోగి',
  'Employees': 'ఉద్యోగులు',
  'Excel': 'ఎక్సెల్',
  'My BCC': 'నా బీసీసీ',
  'My unit': 'నా యూనిట్',
  'Next': 'తర్వాత',
  'No employees yet': 'ఇంకా ఉద్యోగులు లేరు',
  'No PCs yet': 'ఇంకా పీసీలు లేరు',
  'Open': 'తెరవండి',
  'Open a unit to see its employees and add new ones.':
      'ఉద్యోగులను చూడటానికి, చేర్చడానికి యూనిట్‌ను తెరవండి.',
  'PD number example': 'పీడీ నంబర్ ఉదాహరణ',
  'Reports': 'నివేదికలు',
  'Search name or username': 'పేరు లేదా యూజర్‌నేమ్ వెతకండి',
  'Service ID Card': 'సర్వీస్ ఐడీ కార్డ్',
  'Telugu spelling (made automatically, you can change it)':
      'తెలుగు స్పెల్లింగ్ (ఆటోమేటిక్‌గా వస్తుంది, మార్చుకోవచ్చు)',
  'Type in English or Telugu': 'ఇంగ్లీష్ లేదా తెలుగులో టైప్ చేయండి',
  'Units': 'యూనిట్లు',
  'Villages': 'గ్రామాలు',
  'Visakha Dairy': 'విశాఖ డెయిరీ',
  'Works at': 'పనిచేసే చోటు',
  'Write on a slate and hold it in the photo':
      'స్లేట్ మీద రాసి ఫోటోలో పట్టుకోమనండి',
  'Do you want to log out?': 'మీరు లాగ్ అవుట్ అవ్వాలనుకుంటున్నారా?',
  'Nothing here yet. Tap the green button to add.':
      'ఇక్కడ ఇంకా ఏమీ లేదు. చేర్చడానికి ఆకుపచ్చ బటన్ నొక్కండి.',
  'All PD numbers below this will change':
      'దీని కింద ఉన్న అన్ని పీడీ నంబర్లు మారతాయి',
  'S.No': 'క్ర.సం.',
  'All farmers list': 'రైతుల జాబితా',
  'Search by name or code': 'పేరు లేదా కోడ్‌తో వెతకండి',
  'Status': 'స్థితి',
  'Add staff': 'సిబ్బందిని చేర్చండి',
  'Edit staff': 'సిబ్బంది వివరాలు మార్చండి',
  'Staff cards': 'సిబ్బంది కార్డులు',
  'Staff': 'సిబ్బంది',
  'Staff number': 'సిబ్బంది నంబర్',
  'The staff number (DE...) is made when you save': 'సేవ్ చేయగానే సిబ్బంది నంబర్ (DE...) వస్తుంది',
  'Save and make staff number': 'సేవ్ చేసి సిబ్బంది నంబర్ చేయండి',
  'No staff yet': 'ఇంకా సిబ్బంది లేరు',
  'Search name, DE number or mobile': 'పేరు, DE నంబర్ లేదా మొబైల్ వెతకండి',
  'Designation': 'హోదా',
  'Working now': 'ఇప్పుడు పని చేస్తున్నారు',
  'Aadhaar number (leave empty to keep)': 'ఆధార్ నంబర్ (పాతది ఉంచాలంటే ఖాళీగా వదలండి)',
  'Photo': 'ఫోటో',
  'Child date of birth': 'పిల్లల పుట్టిన తేదీ',
  'Child Aadhaar number': 'పిల్లల ఆధార్ నంబర్',
  'Download all cards': 'అన్ని కార్డులు డౌన్‌లోడ్',
  'Download selected cards': 'ఎంచుకున్న కార్డులు డౌన్‌లోడ్',
  'Tick all shown': 'కనిపించేవన్నీ ఎంచుకోండి',
  'Cards are ready': 'కార్డులు సిద్ధం',
  'PC of this village': 'ఈ గ్రామ పీసీ',
  'No PC yet': 'ఇంకా పీసీ లేరు',
};
