import 'package:arcane_ui/arcane_ui.dart' as a;

void _noop([Object? _]) {}

const List<a.RadioOption<int>> _orders = <a.RadioOption<int>>[
  a.RadioOption<int>(value: 0, label: 'Title', description: 'A to Z'),
  a.RadioOption<int>(value: 1, label: 'Author', description: 'By last name'),
];

a.Widget _stack(List<a.Widget> children) =>
    a.Collection(gap: 12, children: children);

/// One of everything whose shape belongs to a family.
final Map<String, a.Widget> parts = <String, a.Widget>{
  'buttons': _stack(<a.Widget>[
    for (final a.ButtonVariant variant in a.ButtonVariant.values)
      a.Button(label: 'Save', variant: variant, onPressed: _noop),
    const a.Button(label: 'Save', disabled: true),
    const a.Button(label: 'Save', loading: true, onPressed: _noop),
  ]),
  'check boxes': _stack(const <a.Widget>[
    a.ArcaneCheckbox(label: 'Read', checked: true, onChanged: _noop),
    a.ArcaneCheckbox(label: 'Read', checked: false, onChanged: _noop),
    a.ArcaneCheckbox(label: 'Read', checked: true, disabled: true),
  ]),
  'switches': _stack(const <a.Widget>[
    a.ArcaneToggleSwitch(label: 'Alarm', value: true, onChanged: _noop),
    a.ArcaneToggleSwitch(label: 'Alarm', value: false, onChanged: _noop),
    a.ArcaneToggleSwitch(label: 'Alarm', value: true, disabled: true),
  ]),
  'radios': const a.ArcaneRadioGroup<int>(
    label: 'Order',
    value: 0,
    options: _orders,
    onChanged: _noop,
  ),
  'radio cards': const a.ArcaneRadioGroup<int>(
    label: 'Order',
    variant: a.RadioGroupVariant.cards,
    value: 0,
    options: _orders,
    onChanged: _noop,
  ),
  'radio buttons': const a.ArcaneRadioGroup<int>(
    label: 'Order',
    variant: a.RadioGroupVariant.buttons,
    value: 0,
    options: _orders,
    onChanged: _noop,
  ),
  'segments': const a.ArcaneToggleButtonGroup(
    options: <String>['Day', 'Week'],
    selectedIndex: 0,
    onChanged: _noop,
  ),
  'slider': const a.ArcaneSlider(label: 'Size', value: 40, onChanged: _noop),
  'range': a.ArcaneSlider.range(
    label: 'Years',
    minValue: 20,
    maxValue: 70,
    onRangeChanged: (_, _) {},
  ),
  'progress': const a.ArcaneProgressBar(value: .6, label: 'Read'),
  'ring': const a.ArcaneCircularProgress(value: .6, size: 80),
  'text field': const a.TextInput(label: 'Title', placeholder: 'Emma'),
  'invalid field': const a.TextInput(
    label: 'Year',
    value: '18681',
    error: 'Enter four digits',
  ),
  'code field': const a.ArcaneOtpInput(label: 'Code', value: '27'),
  'select': const a.ArcaneSelect(
    label: 'Guide',
    value: 'Themes',
    options: <a.ArcaneSelectOption>[
      a.ArcaneSelectOption(label: 'Themes', value: 'Themes'),
    ],
    onChanged: _noop,
  ),
  'date': a.ArcaneDatePicker(
    label: 'Return by',
    value: DateTime(2026, 4, 24),
    onChanged: _noop,
  ),
  'calendar': a.ArcaneCalendar(
    selected: DateTime(2026, 4, 24),
    onSelect: _noop,
  ),
  'tabs': const a.ArcaneTabBar(
    selectedIndex: 0,
    tabs: <a.ArcaneTabBarItem>[
      a.ArcaneTabBarItem(label: 'Open'),
      a.ArcaneTabBarItem(label: 'Finished'),
    ],
    onChanged: _noop,
  ),
  'pagination': const a.ArcanePagination(
    currentPage: 2,
    totalPages: 5,
    onPageChange: _noop,
  ),
  'accordion': const a.ArcaneAccordion(
    items: <a.ArcaneAccordionItem>[
      a.ArcaneAccordionItem(title: 'Walden', content: 'Notes'),
      a.ArcaneAccordionItem(title: 'Emma', content: 'Notes'),
    ],
  ),
  'disclosure': const a.ArcaneDisclosure.bordered(
    summary: a.Text('Walden'),
    child: a.Text('Notes'),
  ),
  'sidebar': const a.ArcaneSidebar(
    children: <a.Widget>[
      a.ArcaneSidebarItem(label: 'Themes', selected: true, onTap: _noop),
      a.ArcaneSidebarItem(label: 'Icons', onTap: _noop),
    ],
  ),
  'badges': const a.ArcaneStatusBadge.success('Finished'),
  'alert': const a.ArcaneAlert.error(title: 'Sync', message: 'Failed'),
  'card': const a.Card(child: a.Text('Walden')),
  'avatar': const a.ArcaneAvatar(
    initials: 'JA',
    label: 'Jane Austen',
    size: a.AvatarSize.lg,
    badge: a.ArcaneAvatarBadge.online(),
  ),
  'keys': const a.ArcaneKbd('Esc'),
  'dialog': a.ArcaneDialog(
    isOpen: true,
    title: 'Edit book',
    onClose: _noop,
    actions: const <a.Widget>[
      a.Button.primary(label: 'Save', onPressed: _noop),
    ],
    child: const a.Text('Walden'),
  ),
  'confirmation': const a.ArcaneConfirmDialog(
    isOpen: true,
    title: 'Delete this list?',
    message: 'Five books',
    onConfirm: _noop,
    onCancel: _noop,
  ),
  'sheet': a.ArcaneSheet.bottom(
    isOpen: true,
    title: 'Filters',
    onClose: _noop,
    child: _stack(const <a.Widget>[
      a.Button(label: 'Clear', onPressed: _noop),
      a.Button(label: 'Apply', onPressed: _noop),
    ]),
  ),
  'command palette': const a.ArcaneCommand(
    isOpen: true,
    onClose: _noop,
    groups: <a.CommandGroup>[
      a.CommandGroup(
        heading: 'Lists',
        items: <a.CommandItem>[
          a.CommandItem(label: 'New list', shortcut: 'Ctrl+N', onSelect: _noop),
        ],
      ),
    ],
  ),
  'menu': a.ArcaneDropdownMenu(
    trigger: const a.Text('Shelf'),
    initiallyOpen: true,
    items: const <a.ArcaneMenuItem>[
      a.MenuItemAction(label: 'New shelf', shortcut: 'N', onSelect: _noop),
      a.MenuItemSeparator(),
      a.MenuItemCheckbox(label: 'Covers', checked: true, onChanged: _noop),
      a.MenuItemAction(label: 'Merge', disabled: true),
    ],
  ),
  'bare marks': _stack(const <a.Widget>[
    a.ToggleSwitch(
      value: true,
      label: '',
      ariaLabel: 'Alarm',
      onChanged: _noop,
    ),
    a.ToggleSwitch(value: false, label: '', ariaLabel: 'Alarm'),
    a.Checkbox(value: true, label: '', ariaLabel: 'Read', onChanged: _noop),
    a.Checkbox(value: false, label: '', ariaLabel: 'Read'),
  ]),
  'toggles': _stack(const <a.Widget>[
    a.ArcaneToggleButton(label: 'Bold', value: true, onChanged: _noop),
    a.ArcaneToggleButton(label: 'Bold', value: false, onChanged: _noop),
  ]),
  'text area': const a.TextArea(label: 'Notes'),
  'editable text': const a.MutableText(
    'Books for the train',
    variant: a.MutableTextStyle.input,
    onChanged: _noop,
  ),
  'locked field': const a.TextInput(
    label: 'Shelf',
    value: 'Archived',
    disabled: true,
  ),
  'data table': a.DataTable<String>(
    items: const <String>['Walden', 'Emma'],
    selectable: true,
    rowLabel: (String item) => item,
    columns: <a.DataColumn<String>>[
      a.DataColumn<String>(
        header: 'Title',
        sortable: true,
        builder: (String item) => a.Text(item),
      ),
    ],
  ),
  'chart': const a.ArcaneChart(
    title: 'Chapters',
    points: <a.ArcaneChartPoint>[
      a.ArcaneChartPoint(label: 'Walden', value: 18),
      a.ArcaneChartPoint(label: 'Emma', value: 55),
    ],
  ),
  'split view': const a.ArcaneResizable(
    height: 160,
    panels: <a.ResizablePanelData>[
      a.ResizablePanelData(label: 'Notes', child: a.Text('Notes')),
      a.ResizablePanelData(label: 'Reader', child: a.Text('Reader')),
    ],
  ),
  'popover': a.ArcanePopover(
    isOpen: true,
    trigger: const a.Text('Width'),
    content: const a.Text('Narrow'),
    onOpenChange: _noop,
  ),
};
