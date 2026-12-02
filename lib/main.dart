import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:math_expressions/math_expressions.dart';

void main() => runApp(const NovaCalcApp());

const Color black = Colors.black;
const Color keyColor = Color(0xFF242424);
const Color white = Colors.white;
const Color muted = Color(0xFFBDBDBD);

class NovaCalcApp extends StatelessWidget {
  const NovaCalcApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'NovaCalc',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: black,
      colorScheme: const ColorScheme.dark(primary: white, surface: black),
      useMaterial3: true,
    ),
    home: const HomePage(),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool scientific = false;
  bool converterTab = false;
  String expression = '0';
  String result = '';
  bool evaluated = false;
  bool inverse = false;
  final List<List<String>> basicRows = const [
    ['AC','⌫','%','÷'],
    ['7','8','9','×'],
    ['4','5','6','−'],
    ['1','2','3','+'],
    ['±','0','.','='],
  ];
  final List<List<String>> scientificRows = const [
    ['2nd','sin','cos','tan','π'],
    ['x²','√x','xʸ','lg','ln'],
    ['(',' )','AC','⌫','%'],
    ['7','8','9','÷','!'],
    ['4','5','6','×','1/x'],
    ['1','2','3','−','+'],
    ['±','0','.','e','='],
  ];

  void tapKey(String key) {
    setState(() {
      if (key == 'AC') { expression = '0'; result = ''; evaluated = false; return; }
      if (key == '⌫') {
        if (expression.isNotEmpty) expression = expression.length == 1 ? '0' : expression.substring(0, expression.length - 1);
        result = ''; evaluated = false; return;
      }
      if (key == '=') { calculate(); return; }
      if (key == '±') {
        if (expression == '0') return;
        expression = expression.startsWith('-') ? expression.substring(1) : '-$expression';
        result = ''; return;
      }
      if (key == '2nd') { inverse = !inverse; return; }
      if (key == 'sin' || key == 'cos' || key == 'tan' || key == 'lg' || key == 'ln' || key == '√x' || key == '1/x' || key == 'x²' || key == '!') {
        applyUnary(key); return;
      }
      if (key == 'π' || key == 'e') {
        appendToken(key == 'π' ? 'pi' : 'e'); return;
      }
      appendToken(key == 'xʸ' ? '^' : key.trim());
    });
  }

  void appendToken(String token) {
    if (evaluated && RegExp(r'^[0-9.]$').hasMatch(token)) expression = '0';
    evaluated = false; result = '';
    if (expression == '0' && RegExp(r'^[0-9.]$').hasMatch(token)) expression = token;
    else expression += token;
  }

  double? evalExpression(String input) {
    try {
      String s = input.replaceAll('×','*').replaceAll('÷','/').replaceAll('−','-');
      s = s.replaceAll('%','/100');
      final p = Parser();
      final exp = p.parse(s);
      final value = exp.evaluate(EvaluationType.REAL, ContextModel());
      if (value is num && value.isFinite) return value.toDouble();
    } catch (_) {}
    return null;
  }

  void calculate() {
    final value = evalExpression(expression);
    if (value == null) { result = 'Error'; evaluated = true; }
    else { result = _format(value); expression = result; evaluated = true; }
  }

  void applyUnary(String key) {
    final n = evalExpression(expression);
    if (n == null) { result = 'Error'; evaluated = true; return; }
    double v;
    switch (key) {
      case 'sin': v = inverse ? math.asin(n) * 180 / math.pi : math.sin(n * math.pi / 180); break;
      case 'cos': v = inverse ? math.acos(n) * 180 / math.pi : math.cos(n * math.pi / 180); break;
      case 'tan': v = inverse ? math.atan(n) * 180 / math.pi : math.tan(n * math.pi / 180); break;
      case 'lg': v = n > 0 ? math.log(n) / math.ln10 : double.nan; break;
      case 'ln': v = n > 0 ? math.log(n) : double.nan; break;
      case '√x': v = n >= 0 ? math.sqrt(n) : double.nan; break;
      case '1/x': v = n != 0 ? 1 / n : double.nan; break;
      case 'x²': v = n * n; break;
      case '!':
        if (n < 0 || n > 170 || n % 1 != 0) { v = double.nan; }
        else { v = 1; for (int i=2;i<=n;i++) { v *= i; } }
        break;
      default: v = n;
    }
    result = v.isFinite ? _format(v) : 'Error';
    expression = result; evaluated = true;
  }

  String _format(double v) {
    if (v == v.roundToDouble() && v.abs() < 1e15) return v.toInt().toString();
    return v.toStringAsPrecision(10).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  }

  @override
  Widget build(BuildContext context) {
    final rows = scientific ? scientificRows : basicRows;
    return Scaffold(
      body: SafeArea(child: Column(children: [
        const SizedBox(height: 8),
        Row(children: [
          IconButton(onPressed: () => setState(() => scientific = !scientific), icon: const Icon(Icons.open_in_full, color: white)),
          const Spacer(),
          _tab('Calculator', !converterTab, () => setState(() => converterTab = false)),
          const SizedBox(width: 24),
          _tab('Converter', converterTab, () => setState(() => converterTab = true)),
          const Spacer(),
          const Padding(padding: EdgeInsets.only(right: 12), child: Icon(Icons.more_vert, color: muted)),
        ]),
        Expanded(child: converterTab ? const ConverterHome() : Column(children: [
          Expanded(child: Container(
            alignment: Alignment.bottomRight,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: SingleChildScrollView(scrollDirection: Axis.horizontal, reverse: true,
              child: Text(result.isNotEmpty ? result : expression,
                maxLines: 1, style: const TextStyle(color: white, fontSize: 48, fontWeight: FontWeight.w300))),
          )),
          Expanded(flex: scientific ? 7 : 5, child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: Column(children: rows.map((row) => Expanded(child: Row(children: row.map((k) => Expanded(child:
              Padding(padding: const EdgeInsets.all(4), child: _button(k)))).toList())).toList()),
          )),
        ])),
      ])),
    );
  }

  Widget _tab(String label, bool active, VoidCallback action) => GestureDetector(
    onTap: action, child: Text(label, style: TextStyle(fontSize: 18, color: active ? white : Colors.white54, fontWeight: active ? FontWeight.w600 : FontWeight.normal)),
  );

  Widget _button(String key) {
    final op = ['AC','⌫','%','÷','×','−','+','='].contains(key);
    final special = ['sin','cos','tan','lg','ln','√x','x²','xʸ','1/x','!','π','e','2nd','±','(',')'].contains(key);
    return Material(
      color: key == '=' ? white : keyColor,
      borderRadius: BorderRadius.circular(21),
      child: InkWell(
        borderRadius: BorderRadius.circular(21),
        onTap: () => tapKey(key == 'xʸ' ? '^' : key),
        child: Center(child: Text(key, style: TextStyle(
          color: key == '=' ? black : (op ? white : (special ? muted : white)),
          fontSize: key.length > 3 ? 16 : 22,
          fontWeight: key == '=' ? FontWeight.w600 : FontWeight.w400,
        ))),
      ),
    );
  }
}

class ConverterHome extends StatelessWidget {
  const ConverterHome({super.key});
  static const items = [
    'Currency','Length','Mass','Area','Time','Finance','Data','Date','Discount',
    'Volume','Numeral system','Speed','Temperature','BMI','GST',
  ];
  static const icons = [
    Icons.currency_exchange,Icons.straighten,Icons.scale,Icons.crop_square,Icons.access_time,
    Icons.account_balance,Icons.storage,Icons.calendar_month,Icons.sell,Icons.view_in_ar,
    Icons.pin,Icons.speed,Icons.thermostat,Icons.monitor_weight,Icons.receipt_long,
  ];
  @override Widget build(BuildContext context) => GridView.builder(
    padding: const EdgeInsets.fromLTRB(12, 40, 12, 20),
    itemCount: items.length,
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, childAspectRatio: 1.15, crossAxisSpacing: 8, mainAxisSpacing: 18),
    itemBuilder: (context, i) => InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ConverterPage(category: items[i]))),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icons[i], size: 29, color: white), const SizedBox(height: 10),
        Text(items[i], textAlign: TextAlign.center, style: const TextStyle(color: white, fontSize: 14)),
      ]),
    ),
  );
}

class ConverterPage extends StatefulWidget {
  final String category;
  const ConverterPage({super.key, required this.category});
  @override State<ConverterPage> createState() => _ConverterPageState();
}

class _ConverterPageState extends State<ConverterPage> {
  static const currencyList = [
"AED — UAE Dirham",
"AFN — Afghani",
"ALL — Lek",
"AMD — Armenian Dram",
"ANG — Netherlands Antillean Guilder",
"AOA — Kwanza",
"ARS — Argentine Peso",
"AUD — Australian Dollar",
"AWG — Aruban Florin",
"AZN — Azerbaijan Manat",
"BAM — Convertible Mark",
"BBD — Barbados Dollar",
"BDT — Taka",
"BGN — Bulgarian Lev",
"BHD — Bahraini Dinar",
"BIF — Burundi Franc",
"BMD — Bermudian Dollar",
"BND — Brunei Dollar",
"BOB — Boliviano",
"BOV — Mvdol",
"BRL — Brazilian Real",
"BSD — Bahamian Dollar",
"BTN — Ngultrum",
"BWP — Pula",
"BYN — Belarusian Ruble",
"BZD — Belize Dollar",
"CAD — Canadian Dollar",
"CDF — Congolese Franc",
"CHE — WIR Euro",
"CHF — Swiss Franc",
"CHW — WIR Franc",
"CLF — Unidad de Fomento",
"CLP — Chilean Peso",
"CNY — Yuan Renminbi",
"COP — Colombian Peso",
"COU — Unidad de Valor Real",
"CRC — Costa Rican Colon",
"CUC — Peso Convertible",
"CUP — Cuban Peso",
"CVE — Cabo Verde Escudo",
"CZK — Czech Koruna",
"DJF — Djibouti Franc",
"DKK — Danish Krone",
"DOP — Dominican Peso",
"DZD — Algerian Dinar",
"EGP — Egyptian Pound",
"ERN — Nakfa",
"ETB — Ethiopian Birr",
"EUR — Euro",
"FJD — Fiji Dollar",
"FKP — Falkland Islands Pound",
"GBP — Pound Sterling",
"GEL — Lari",
"GHS — Ghana Cedi",
"GIP — Gibraltar Pound",
"GMD — Dalasi",
"GNF — Guinean Franc",
"GTQ — Quetzal",
"GYD — Guyana Dollar",
"HKD — Hong Kong Dollar",
"HNL — Lempira",
"HRK — Kuna",
"HTG — Gourde",
"HUF — Forint",
"IDR — Rupiah",
"ILS — New Israeli Sheqel",
"INR — Indian Rupee",
"IQD — Iraqi Dinar",
"IRR — Iranian Rial",
"ISK — Iceland Krona",
"JMD — Jamaican Dollar",
"JOD — Jordanian Dinar",
"JPY — Yen",
"KES — Kenyan Shilling",
"KGS — Som",
"KHR — Riel",
"KMF — Comorian Franc",
"KPW — North Korean Won",
"KRW — Won",
"KWD — Kuwaiti Dinar",
"KYD — Cayman Islands Dollar",
"KZT — Tenge",
"LAK — Lao Kip",
"LBP — Lebanese Pound",
"LKR — Sri Lanka Rupee",
"LRD — Liberian Dollar",
"LSL — Loti",
"LYD — Libyan Dinar",
"MAD — Moroccan Dirham",
"MDL — Moldovan Leu",
"MGA — Malagasy Ariary",
"MKD — Denar",
"MMK — Kyat",
"MNT — Tugrik",
"MOP — Pataca",
"MRU — Ouguiya",
"MUR — Mauritius Rupee",
"MVR — Rufiyaa",
"MWK — Malawi Kwacha",
"MXN — Mexican Peso",
"MXV — Mexican Unidad de Inversion (UDI)",
"MYR — Malaysian Ringgit",
"MZN — Mozambique Metical",
"NAD — Namibia Dollar",
"NGN — Naira",
"NIO — Cordoba Oro",
"NOK — Norwegian Krone",
"NPR — Nepalese Rupee",
"NZD — New Zealand Dollar",
"OMR — Rial Omani",
"PAB — Balboa",
"PEN — Sol",
"PGK — Kina",
"PHP — Philippine Peso",
"PKR — Pakistan Rupee",
"PLN — Zloty",
"PYG — Guarani",
"QAR — Qatari Rial",
"RON — Romanian Leu",
"RSD — Serbian Dinar",
"RUB — Russian Ruble",
"RWF — Rwanda Franc",
"SAR — Saudi Riyal",
"SBD — Solomon Islands Dollar",
"SCR — Seychelles Rupee",
"SDG — Sudanese Pound",
"SEK — Swedish Krona",
"SGD — Singapore Dollar",
"SHP — Saint Helena Pound",
"SLE — Leone",
"SLL — Leone",
"SOS — Somali Shilling",
"SRD — Surinam Dollar",
"SSP — South Sudanese Pound",
"STN — Dobra",
"SVC — El Salvador Colon",
"SYP — Syrian Pound",
"SZL — Lilangeni",
"THB — Baht",
"TJS — Somoni",
"TMT — Turkmenistan New Manat",
"TND — Tunisian Dinar",
"TOP — Pa’anga",
"TRY — Turkish Lira",
"TTD — Trinidad and Tobago Dollar",
"TWD — New Taiwan Dollar",
"TZS — Tanzanian Shilling",
"UAH — Hryvnia",
"UGX — Uganda Shilling",
"USD — US Dollar",
"USN — US Dollar (Next day)",
"UYI — Uruguay Peso en Unidades Indexadas (UI)",
"UYU — Peso Uruguayo",
"UYW — Unidad Previsional",
"UZS — Uzbekistan Sum",
"VED — Bolívar Soberano",
"VES — Bolívar Soberano",
"VND — Dong",
"VUV — Vatu",
"WST — Tala",
"XAF — CFA Franc BEAC",
"XCD — East Caribbean Dollar",
"XDR — Special Drawing Rights",
"XOF — CFA Franc BCEAO",
"XPF — CFP Franc",
"YER — Yemeni Rial",
"ZAR — Rand",
"ZMW — Zambian Kwacha",
"ZWL — Zimbabwe Dollar"
  ];
  final amountController = TextEditingController(text: '1');
  String from = '', to = '';
  String output = '';
  bool loading = false;
  Map<String,dynamic> rates = {};

  static const Map<String,Map<String,double>> units = {
    'Length': {'Meter':1,'Kilometer':1000,'Centimeter':0.01,'Millimeter':0.001,'Mile':1609.344,'Yard':0.9144,'Foot':0.3048,'Inch':0.0254,'Nautical mile':1852},
    'Mass': {'Kilogram':1,'Gram':0.001,'Milligram':0.000001,'Metric ton':1000,'Pound':0.45359237,'Ounce':0.028349523},
    'Area': {'Square meter':1,'Square kilometer':1000000,'Square centimeter':0.0001,'Square foot':0.09290304,'Square yard':0.83612736,'Acre':4046.8564,'Hectare':10000},
    'Time': {'Second':1,'Millisecond':0.001,'Minute':60,'Hour':3600,'Day':86400,'Week':604800,'Year (365 days)':31536000},
    'Data': {'Bit':0.125,'Byte':1,'Kilobyte':1024,'Megabyte':1048576,'Gigabyte':1073741824,'Terabyte':1099511627776},
    'Volume': {'Liter':1,'Milliliter':0.001,'Cubic meter':1000,'Cubic centimeter':0.001,'US gallon':3.785411784,'US quart':0.946352946,'US pint':0.473176473,'Cup':0.236588236,'Tablespoon':0.014786765,'Teaspoon':0.004928922},
    'Speed': {'Meter/second':1,'Kilometer/hour':0.277777778,'Mile/hour':0.44704,'Foot/second':0.3048,'Knot':0.514444},
    'Pressure': {'Pascal':1,'Kilopascal':1000,'Bar':100000,'Atmosphere':101325,'PSI':6894.757},
    'Energy': {'Joule':1,'Kilojoule':1000,'Calorie':4.184,'Kilocalorie':4184,'Watt-hour':3600,'Kilowatt-hour':3600000},
    'Power': {'Watt':1,'Kilowatt':1000,'Horsepower':745.7},
    'Angle': {'Degree':1,'Radian':57.2957795,'Gradian':0.9},
    'Numeral system': {'Decimal':10,'Binary':2,'Octal':8,'Hexadecimal':16},
  };
  List<String> get options {
    if (widget.category == 'Currency') return currencyList;
    if (widget.category == 'Temperature') return ['Celsius','Fahrenheit','Kelvin'];
    if (widget.category == 'Discount') return ['Discount percentage','Original price','Discount amount'];
    if (widget.category == 'GST') return ['GST 0%','GST 5%','GST 12%','GST 18%','GST 28%'];
    if (widget.category == 'BMI') return ['Metric (kg, cm)'];
    if (widget.category == 'Finance') return ['Simple interest','Compound interest'];
    if (widget.category == 'Date') return ['Days','Weeks','Months (30 days)','Years (365 days)'];
    return (units[widget.category]?.keys.toList() ?? ['Unit']);
  }

  @override void initState() {
    super.initState();
    final opts = options;
    from = opts.first;
    to = opts.length > 1 ? opts[1] : opts.first;
    if (widget.category == 'Currency') { from = 'INR — Indian Rupee'; to = 'USD — United States Dollar'; loadRates(); }
    WidgetsBinding.instance.addPostFrameCallback((_) => convert());
  }
  @override void dispose() { amountController.dispose(); super.dispose(); }

  Future<void> loadRates() async {
    setState(() { loading = true; output = 'Loading live exchange rates…'; });
    try {
      final response = await http.get(Uri.parse('https://open.er-api.com/v6/latest/USD')).timeout(const Duration(seconds: 15));
      final data = jsonDecode(response.body);
      if (data['result'] == 'success') rates = Map<String,dynamic>.from(data['rates']);
    } catch (_) {}
    if (mounted) { setState(() => loading = false); convert(); }
  }

  void convert() {
    final n = double.tryParse(amountController.text.trim());
    if (n == null) { setState(() => output = 'Enter a valid number'); return; }
    double? value;
    final cat = widget.category;
    if (cat == 'Currency') {
      final a = from.split(' — ').first, b = to.split(' — ').first;
      if (rates[a] is num && rates[b] is num) value = (n / (rates[a] as num) * (rates[b] as num)).toDouble();
      else { setState(() => output = loading ? 'Loading live exchange rates…' : 'Rates unavailable. Check internet and refresh.'); return; }
    } else if (cat == 'Temperature') {
      final c = from == 'Celsius' ? n : from == 'Fahrenheit' ? (n-32)*5/9 : n-273.15;
      value = to == 'Celsius' ? c : to == 'Fahrenheit' ? c*9/5+32 : c+273.15;
    } else if (cat == 'Numeral system') {
      try {
        final decimal = n.toInt();
        final base = units[cat]![to]!.toInt();
        setState(() => output = int.parse(decimal.toString()).toRadixString(base).toUpperCase());
        return;
      } catch (_) { setState(() => output = 'Invalid number'); return; }
    } else if (cat == 'Discount') {
      final parts = amountController.text.split(',');
      if (parts.length != 2) { setState(() => output = 'Enter price,discount% (e.g. 1000,10)'); return; }
      final price = double.tryParse(parts[0]) ?? 0;
      final pct = double.tryParse(parts[1]) ?? 0;
      value = price * (1 - pct / 100);
    } else if (cat == 'GST') {
      final parts = amountController.text.split(',');
      if (parts.length != 2) { setState(() => output = 'Enter amount,GST% (e.g. 1000,18)'); return; }
      final amount = double.tryParse(parts[0]) ?? 0;
      final pct = double.tryParse(parts[1]) ?? 0;
      value = amount * pct / 100;
    } else if (cat == 'BMI') {
      final parts = amountController.text.split(',');
      if (parts.length != 2) { setState(() => output = 'Enter weight,height in kg,cm (e.g. 70,175)'); return; }
      final w=double.tryParse(parts[0])??0, h=(double.tryParse(parts[1])??0)/100;
      value = h>0 ? w/(h*h) : null;
    } else if (cat == 'Finance') {
      final parts = amountController.text.split(',');
      if (parts.length != 3) { setState(() => output = 'Enter principal,rate%,years (e.g. 10000,8,2)'); return; }
      final p=double.tryParse(parts[0])??0, r=(double.tryParse(parts[1])??0)/100, t=double.tryParse(parts[2])??0;
      value = (to == 'Simple interest' ? p*r*t : p*math.pow(1+r,t)).toDouble();
    } else if (cat == 'Date') {
      final factor = {'Days':1.0,'Weeks':7.0,'Months (30 days)':30.0,'Years (365 days)':365.0};
      value = n * factor[from]! / factor[to]!;
    } else {
      final map = units[cat]!;
      value = n * map[from]! / map[to]!;
    }
    setState(() => output = value == null || !value.isFinite ? 'Cannot calculate' : _fmt(value));
  }

  String _fmt(double x) => x.abs() < 1e-9 ? '0' : x.toStringAsPrecision(10).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  Widget _selector(String value, ValueChanged<String?> onChanged) => DropdownButtonFormField<String>(
    value: value, isExpanded: true, dropdownColor: keyColor,
    decoration: const InputDecoration(border: OutlineInputBorder(), enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white24))),
    items: options.map((x) => DropdownMenuItem(value:x, child:Text(x, overflow:TextOverflow.ellipsis, style:const TextStyle(color:white)))).toList(),
    onChanged: onChanged,
  );

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(backgroundColor:black, foregroundColor:white, title:Text(widget.category), centerTitle:true),
    body: Padding(padding:const EdgeInsets.all(20), child: Column(crossAxisAlignment:CrossAxisAlignment.stretch, children:[
      if (widget.category == 'BMI') const Text('Enter weight,height in kg and cm (e.g. 70,175).',style:TextStyle(color:muted)),\n      if (widget.category == 'Discount') const Text('Enter price,discount percentage (e.g. 1000,10). Result is price after discount.',style:TextStyle(color:muted)),\n      if (widget.category == 'GST') const Text('Enter amount,GST percentage (e.g. 1000,18). Result is GST amount.',style:TextStyle(color:muted)),
      if (widget.category == 'Finance') const Text('Enter principal, annual rate %, years separated by commas.',style:TextStyle(color:muted)),
      const SizedBox(height:14),
      TextField(controller:amountController, keyboardType:const TextInputType.numberWithOptions(decimal:true,signed:true), style:const TextStyle(color:white,fontSize:20),
        decoration:const InputDecoration(labelText:'Value',labelStyle:TextStyle(color:muted),border:OutlineInputBorder(),enabledBorder:OutlineInputBorder(borderSide:BorderSide(color:Colors.white24))),
        onChanged:(_)=>convert()),
      const SizedBox(height:16),
      if (!['BMI','Discount','GST'].contains(widget.category)) ...[
        _selector(from,(v){if(v!=null){setState(()=>from=v);convert();}}),
        const Padding(padding:EdgeInsets.symmetric(vertical:10),child:Icon(Icons.swap_vert,color:white,size:28)),
        _selector(to,(v){if(v!=null){setState(()=>to=v);convert();}}),
      ],
      const SizedBox(height:24),
      Container(padding:const EdgeInsets.all(18),decoration:BoxDecoration(color:keyColor,borderRadius:BorderRadius.circular(16)),
        child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          const Text('RESULT',style:TextStyle(color:muted,fontSize:12,letterSpacing:1.2)),
          const SizedBox(height:8),Text(output,style:const TextStyle(color:white,fontSize:24,fontWeight:FontWeight.w600)),
        ])),
      if(widget.category=='Currency') Padding(padding:const EdgeInsets.only(top:12),child:TextButton.icon(onPressed:loading?null:loadRates,icon:const Icon(Icons.refresh),label:const Text('Refresh exchange rates'))),
      if(widget.category=='GST') const Padding(padding:EdgeInsets.only(top:12),child:Text('GST result shows the GST amount for the selected rate.',style:TextStyle(color:muted))),
      if(widget.category=='Discount') const Padding(padding:EdgeInsets.only(top:12),child:Text('Choose Original price, Discount percentage or Discount amount to calculate.',style:TextStyle(color:muted))),
    ])),
  );
}
