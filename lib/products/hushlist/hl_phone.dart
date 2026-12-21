// The app's screens drawn as phones for the marketing page. Each phone runs the
// real app widgets (the event screen, the add form, new event) on sample data,
// laid out at a phone's width and scaled down, so the picture is the app.
// Every item, store and name is a sample; nothing in a phone can be pressed.
import 'package:flutter/material.dart';

import 'app/hl_app_page.dart';
import 'app/hl_event_view.dart';
import 'app/hl_models.dart';
import 'doc/hl_doc.dart';
import 'hl_chrome.dart';
import 'hl_parts.dart';
import 'hl_theme.dart';

enum PhoneScreen { start, rules, add, partner, own, unwrap }

const _mara = 'mara', _theo = 'theo';

HLWish _wish(
  String id,
  Art art,
  String title,
  String store,
  num price,
  int priority, {
  num? added,
  String note = '',
}) => HLWish(
  id: id,
  owner: _theo,
  url: 'https://$id.example/shop',
  title: title,
  store: store,
  note: note,
  kind: '',
  image: 'art:${art.name}',
  price: price,
  addedPrice: added ?? price,
  priority: priority,
  createdAt: DateTime(2026, 11, 20),
);

final _wishes = [
  _wish('mug', Art.mug, 'Pour-over set, matte green', 'Kiln & Co.', 58, 2),
  _wish('lamp', Art.lamp, 'Brass desk lamp', 'Lumen Home', 60, 2),
  _wish('book', Art.book, 'Field Notes for a Slow Year', 'Pageturner', 24, 1),
  _wish(
    'scarf',
    Art.scarf,
    'Merino scarf, plum',
    'Northfield',
    79,
    0,
    added: 91,
  ),
  _wish('shoe', Art.shoe, 'Trail runners, grey', 'Ridgeline', 135, 1),
];

final _draft = _wish(
  'kilnandco',
  Art.mug,
  'Pour-over set, matte green',
  'Kiln & Co.',
  58,
  2,
  note: 'Size M. The green one, not the grey.',
);

HLClaim _claim(HLWish w, String by, String forUid) => HLClaim(
  id: 'c-${w.id}',
  claimer: by,
  forUid: forUid,
  title: w.title,
  store: w.store,
  image: w.image,
  wishId: w.id,
  price: w.price,
  surprise: false,
);

HLEvent _event({
  bool open = false,
  List<String> agreed = const [_mara, _theo],
}) {
  final now = DateTime.now();
  final day = DateTime(now.year, now.month, now.day, 8);
  return HLEvent(
    id: 'MT7K2Q4P',
    name: 'Christmas 2026',
    occasion: 'Christmas',
    owner: _mara,
    ribbon: Ribbon.holly,
    cap: 150,
    gifts: 4,
    asks: const ['A want', 'A need', 'To wear', 'To read'],
    members: const [_mara, _theo],
    agreed: agreed,
    names: const {_mara: 'Mara', _theo: 'Theo'},
    bought: const {_mara: 2, _theo: 4},
    openOn: open ? day : day.add(const Duration(days: 16)),
    buyBy: day.add(const Duration(days: 11)),
    hidden: true,
  );
}

HLEventData _data(HLEvent e, {List<HLClaim> mine = const []}) => HLEventData(
  event: Stream.value(e),
  wishes: Stream.value(_wishes),
  mine: Stream.value(mine),
  ratings: Stream.value({'c-mug': Landing.nailed}),
  invites: Stream.value(const []),
  forMe: () =>
      Stream.value([for (final w in _wishes.take(4)) _claim(w, _mara, _theo)]),
  history: Future.value(const []),
);

class HLPhone extends StatefulWidget {
  final PhoneScreen screen;
  const HLPhone(this.screen, {super.key});

  static const width = 296.0;
  static const height = 612.0;

  /// The width the app is laid out at inside the frame, before it is scaled down.
  static const _logical = 390.0;

  @override
  State<HLPhone> createState() => _HLPhoneState();
}

class _HLPhoneState extends State<HLPhone> {
  final _bar = ValueNotifier<Widget?>(null);
  final _lead = ValueNotifier<Widget?>(null);

  Widget _screen() {
    Widget event(
      String me,
      HLEvent e, {
      int tab = 0,
      bool adding = false,
      List<HLClaim> mine = const [],
      Set<String> opened = const {},
    }) => HLMe(
      uid: me,
      child: HLEventView(
        eventId: e.id,
        onBack: () {},
        data: _data(e, mine: mine),
        tab: tab,
        adding: adding,
        opened: opened,
        draft: adding ? _draft : null,
      ),
    );
    return switch (widget.screen) {
      PhoneScreen.start => HLCreate(onBack: () {}, onDone: (_) {}),
      PhoneScreen.rules => event(_mara, _event(agreed: const [_theo]), tab: 2),
      PhoneScreen.add => event(_theo, _event(), tab: 1, adding: true),
      PhoneScreen.partner => event(
        _mara,
        _event(),
        mine: [
          _claim(_wishes[0], _mara, _theo),
          _claim(_wishes[1], _mara, _theo),
        ],
      ),
      PhoneScreen.own => event(_theo, _event(), tab: 1),
      PhoneScreen.unwrap => event(
        _theo,
        _event(open: true),
        tab: 3,
        opened: const {'c-mug'},
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    const inner = Size(HLPhone.width - 16, HLPhone.height - 16);
    final scale = inner.width / HLPhone._logical;
    final logical = Size(HLPhone._logical, inner.height / scale);
    return Container(
      width: HLPhone.width,
      height: HLPhone.height,
      decoration: BoxDecoration(
        color: c.phoneFrame,
        borderRadius: BorderRadius.circular(44),
        border: c.dark ? Border.all(color: c.rule) : null,
        boxShadow: const [
          BoxShadow(
            color: Color(0x59221C18),
            blurRadius: 70,
            offset: Offset(0, 60),
            spreadRadius: -44,
          ),
        ],
      ),
      padding: const EdgeInsets.all(8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(36),
        child: ColoredBox(
          color: c.paper,
          child: FittedBox(
            child: SizedBox.fromSize(
              size: logical,
              child: MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  size: logical,
                  textScaler: TextScaler.noScaling,
                  padding: EdgeInsets.zero,
                  viewPadding: EdgeInsets.zero,
                  viewInsets: EdgeInsets.zero,
                ),
                child: IgnorePointer(
                  child: ExcludeSemantics(
                    child: ExcludeFocus(
                      child: HLBottomBar(
                        slot: _bar,
                        lead: _lead,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _StatusBar(c),
                            ValueListenableBuilder<Widget?>(
                              valueListenable: _lead,
                              builder: (context, lead, _) => HLNav(
                                lead: lead,
                                trailing: HLButton(
                                  'Sign out',
                                  ghost: true,
                                  small: true,
                                  onTap: () {},
                                ),
                              ),
                            ),
                            Expanded(
                              child: ClipRect(
                                child: SingleChildScrollView(
                                  physics: const NeverScrollableScrollPhysics(),
                                  child: _screen(),
                                ),
                              ),
                            ),
                            ValueListenableBuilder<Widget?>(
                              valueListenable: _bar,
                              builder: (_, bar, _) =>
                                  bar ?? const SizedBox.shrink(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusBar extends StatelessWidget {
  final HLColors c;
  const _StatusBar(this.c);

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 50,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(32, 0, 32, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('9:41', style: hlSans(15, c.ink, weight: FontWeight.w700)),
          Container(
            width: 28,
            height: 13,
            decoration: BoxDecoration(
              border: Border.all(color: c.ink, width: 1.6),
              borderRadius: BorderRadius.circular(4),
            ),
            padding: const EdgeInsets.all(2),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: .7,
                child: ColoredBox(color: c.ink),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
