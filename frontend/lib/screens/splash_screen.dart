import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../main.dart';
import '../config/lang_provider.dart';
import '../config/translations.dart';
import '../widgets/language_selector.dart';

// ════════════════════════════════════════════════════════════════
// SPLASH SCREEN — Langue → Consentement → App
// ════════════════════════════════════════════════════════════════
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashState();
}

class _SplashState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();
  late final Animation<double> _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);

  int _step = 0; // 0=splash, 1=langue, 2=consentement

  @override
  void initState() {
    super.initState();
    _checkFlow();
  }

  Future<void> _checkFlow() async {
    await Future.delayed(const Duration(milliseconds: 1400));
    if (!mounted) return;
    final prefs   = await SharedPreferences.getInstance();
    final langSet = prefs.getString('lang') != null;
    final consent = prefs.getBool('data_consent');
    if (!langSet) {
      setState(() => _step = 1);
    } else if (consent == null) {
      setState(() => _step = 2);
    } else {
      _redirect(prefs);
    }
  }

  void _redirect(SharedPreferences prefs) {
    final token = prefs.getString('token');
    if (mounted) Navigator.pushReplacementNamed(context, token != null ? '/home' : '/login');
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    if (_step == 2) return _ConsentView(onDone: () async {
      final p = await SharedPreferences.getInstance();
      _redirect(p);
    });
    if (_step == 1) return _LangView(onDone: () => setState(() => _step = 2));
    return _SplashView(fade: _fade);
  }
}

class _SplashView extends StatelessWidget {
  final Animation<double> fade;
  const _SplashView({required this.fade});
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: C.primary,
    body: FadeTransition(opacity: fade, child: Center(child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(width:110,height:110,
          decoration: const BoxDecoration(color:Colors.white, shape:BoxShape.circle,
            boxShadow:[BoxShadow(color:Colors.black26,blurRadius:24)]),
          child: const Center(child: Icon(Icons.local_hospital, size: 55, color: C.primary))),
        const SizedBox(height:28),
        const Text('MédiBot Cameroun',
            style:TextStyle(color:Colors.white,fontSize:28,fontWeight:FontWeight.bold)),
        const SizedBox(height:8),
        Text('Assistant Médical Intelligent',
            style:TextStyle(color:Colors.white.withOpacity(.85),fontSize:15)),
        const SizedBox(height:6),
        Text('🇨🇲  Français • English • Fulfuldé • Ewondo • Bulu • Bassa • Hausa',
            style:TextStyle(color:Colors.white.withOpacity(.65),fontSize:11),
            textAlign:TextAlign.center),
        const SizedBox(height:60),
        const SizedBox(width:36,height:36,
            child:CircularProgressIndicator(color:Colors.white,strokeWidth:3)),
      ],
    ))),
  );
}

class _LangView extends StatelessWidget {
  final VoidCallback onDone;
  const _LangView({required this.onDone});
  @override
  Widget build(BuildContext context) {
    final lp = context.watch<LangProvider>();
    return Scaffold(
      backgroundColor: C.primary,
      body: SafeArea(child: Column(children: [
        Padding(padding: const EdgeInsets.symmetric(vertical:28,horizontal:24),
          child: Column(children: [
            const Icon(Icons.local_hospital, size: 50, color: Colors.white),
            const SizedBox(height:12),
            const Text('MédiBot Cameroun',
                style:TextStyle(color:Colors.white,fontSize:22,fontWeight:FontWeight.bold)),
            const SizedBox(height:8),
            Text(lp.t('choose_language'),
                style:TextStyle(color:Colors.white.withOpacity(.85),fontSize:16)),
          ])),
        Expanded(child: Container(
          decoration: const BoxDecoration(color:C.bg,
            borderRadius:BorderRadius.vertical(top:Radius.circular(28))),
          padding: const EdgeInsets.fromLTRB(20,24,20,20),
          child: Column(children: [
            Expanded(child: SingleChildScrollView(child: Column(
              children: kLanguageNames.entries.map((entry) {
                final code=entry.key; final info=entry.value;
                final sel=lp.lang==code;
                return GestureDetector(
                  onTap: () => lp.setLang(code),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds:200),
                    margin: const EdgeInsets.only(bottom:10),
                    padding: const EdgeInsets.symmetric(horizontal:16,vertical:14),
                    decoration: BoxDecoration(
                      color: sel ? C.primary.withOpacity(.08) : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: sel ? C.primary : C.border, width: sel ? 2 : 1)),
                    child: Row(children: [
                      Text(info['flag']!,style:const TextStyle(fontSize:26)),
                      const SizedBox(width:14),
                      Expanded(child: Column(crossAxisAlignment:CrossAxisAlignment.start, children: [
                        Text(info['native']!,style:TextStyle(
                          fontSize:15,fontWeight:FontWeight.w600,
                          color: sel ? C.primary : C.dark)),
                        if (info['name'] != info['native'])
                          Text(info['name']!,style:const TextStyle(fontSize:12,color:C.grey)),
                      ])),
                      if (sel)
                        Container(width:24,height:24,
                          decoration:const BoxDecoration(color:C.primary,shape:BoxShape.circle),
                          child:const Icon(Icons.check,color:Colors.white,size:16))
                      else
                        Container(width:24,height:24,
                          decoration:BoxDecoration(border:Border.all(color:C.border,width:2),shape:BoxShape.circle)),
                    ]),
                  ),
                );
              }).toList(),
            ))),
            const SizedBox(height:12),
            SizedBox(width:double.infinity,
              child: ElevatedButton(onPressed: onDone, child: Text(lp.t('continue')))),
          ]),
        )),
      ])),
    );
  }
}

class _ConsentView extends StatefulWidget {
  final VoidCallback onDone;
  const _ConsentView({required this.onDone});
  @override
  State<_ConsentView> createState() => _ConsentState();
}

class _ConsentState extends State<_ConsentView> {
  bool _analytics = true;
  bool _research  = false;
  bool _loading   = false;

  Future<void> _accept() async {
    setState(() => _loading = true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('data_consent', true);
    await prefs.setBool('consent_analytics', _analytics);
    await prefs.setBool('consent_research', _research);
    await prefs.setString('consent_date', DateTime.now().toIso8601String());
    setState(() => _loading = false);
    widget.onDone();
  }

  Future<void> _decline() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('data_consent', false);
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final lp = context.watch<LangProvider>();
    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment:CrossAxisAlignment.start, children:[
          const SizedBox(height:20),
          Center(child: Column(children:[
            Container(width:80,height:80,
              decoration:BoxDecoration(color:C.primary.withOpacity(.1),shape:BoxShape.circle,
                border:Border.all(color:C.primary.withOpacity(.3),width:2)),
              child:const Center(child:Icon(Icons.lock_outline, size: 40, color: C.primary))),
            const SizedBox(height:16),
            Text(lp.t('data_consent_title'),
                style:const TextStyle(fontSize:22,fontWeight:FontWeight.bold,color:C.dark)),
            const SizedBox(height:4),
            const Text('MédiBot Cameroun',style:TextStyle(color:C.grey,fontSize:14)),
          ])),
          const SizedBox(height:24),
          Container(padding:const EdgeInsets.all(16),
            decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(14),border:Border.all(color:C.border)),
            child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(lp.t('data_consent_body'),style:const TextStyle(fontSize:13,color:C.dark,height:1.6)),
              const SizedBox(height:12),
              const Divider(),
              const SizedBox(height:8),
              Text(lp.t('data_consent_items'),style:const TextStyle(fontSize:12,color:C.grey,height:1.8)),
            ])),
          const SizedBox(height:20),
          const Text('Paramètres',style:TextStyle(fontSize:15,fontWeight:FontWeight.bold,color:C.dark)),
          const SizedBox(height:10),
          _tile('','Amélioration du service',
              'Données d\'utilisation anonymisées pour améliorer MédiBot', _analytics, true,
              (v) => setState(() => _analytics = v)),
          _tile('','Recherche en santé publique',
              lp.t('data_anonymous'), _research, false,
              (v) => setState(() => _research = v)),
          const SizedBox(height:16),
          Container(padding:const EdgeInsets.all(12),
            decoration:BoxDecoration(color:C.primary.withOpacity(.05),borderRadius:BorderRadius.circular(10),border:Border.all(color:C.primary.withOpacity(.2))),
            child:Text(lp.t('data_rights'),style:const TextStyle(fontSize:11,color:C.grey,height:1.5))),
          const SizedBox(height:24),
          SizedBox(width:double.infinity,
            child:ElevatedButton(onPressed:_loading?null:_accept,
              child:_loading
                  ? const SizedBox(width:20,height:20,child:CircularProgressIndicator(color:Colors.white,strokeWidth:2))
                  : Text(lp.t('data_consent_accept')))),
          const SizedBox(height:10),
          SizedBox(width:double.infinity,
            child:TextButton(onPressed:_decline, child:Text(lp.t('data_consent_decline'),style:const TextStyle(color:C.grey)))),
          const SizedBox(height:20),
        ]),
      )),
    );
  }

  Widget _tile(String emoji, String title, String sub, bool val, bool required, ValueChanged<bool> onChanged) =>
      Container(margin:const EdgeInsets.only(bottom:10),
        padding:const EdgeInsets.symmetric(horizontal:14,vertical:12),
        decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(12),
          border:Border.all(color:val?C.primary.withOpacity(.4):C.border)),
        child:Row(children:[
          Text(emoji,style:const TextStyle(fontSize:22)),
          const SizedBox(width:12),
          Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Row(children:[
              Text(title,style:const TextStyle(fontWeight:FontWeight.w600,fontSize:13,color:C.dark)),
              if(required)...[const SizedBox(width:6),
                Container(padding:const EdgeInsets.symmetric(horizontal:6,vertical:2),
                  decoration:BoxDecoration(color:C.primary.withOpacity(.1),borderRadius:BorderRadius.circular(4)),
                  child:const Text('Requis',style:TextStyle(fontSize:10,color:C.primary)))],
            ]),
            const SizedBox(height:2),
            Text(sub,style:const TextStyle(fontSize:11,color:C.grey)),
          ])),
          Switch(value:val,onChanged:required?null:onChanged,activeColor:C.primary),
        ]));
}

// ════════════════════════════════════════════════════════════════
// LOGIN SCREEN — Identifiant unique (PAS de mot de passe)
// + Accès Médecin (lecture dossier patient à distance, sans mdp)
// ════════════════════════════════════════════════════════════════
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginState();
}

class _LoginState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _idC  = TextEditingController();
  bool _loading = false;
  String? _error;

  Future<void> _login() async {
    if (!_form.currentState!.validate()) return;
    setState(() { _loading = true; _error = null; });
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = _idC.text.trim().toLowerCase();
      await prefs.setString('token', 'token_${id.hashCode}');
      await prefs.setString('user_email', id);
      await prefs.setBool('is_doctor_view', false);
      if (mounted) Navigator.pushReplacementNamed(context, '/home');
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _doctorAccess() async {
    final idCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Row(children:[Icon(Icons.local_hospital, color: C.secondary), SizedBox(width: 8), Text('Accès Médecin')]),
        content: Column(mainAxisSize:MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children:[
          const Text('Entrez l\'identifiant du patient pour consulter son dossier médical à distance.',
              style:TextStyle(fontSize:13,color:C.grey)),
          const SizedBox(height:16),
          TextField(controller:idCtrl,
            decoration:const InputDecoration(
              labelText:'Identifiant patient (email ou code)',
              hintText:'ex: CM-0042 ou jean@email.com',
              prefixIcon:Icon(Icons.person_search_outlined))),
          const SizedBox(height:8),
          Container(padding:const EdgeInsets.all(8),
            decoration: BoxDecoration(color: C.secondary.withOpacity(.08), borderRadius: BorderRadius.circular(8)),
            child: const Text(' Aucun mot de passe requis pour consulter en lecture.',
                style: TextStyle(fontSize: 11, color: C.secondary))),
        ]),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(context,false), child:const Text('Annuler')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: C.secondary),
            onPressed:()=>Navigator.pop(context,true), child:const Text('Consulter')),
        ],
      ),
    );
    if (ok == true && idCtrl.text.isNotEmpty) {
      final prefs = await SharedPreferences.getInstance();
      final id = idCtrl.text.trim().toLowerCase();
      await prefs.setString('token', 'doctor_${id.hashCode}');
      await prefs.setString('user_email', id);
      await prefs.setBool('is_doctor_view', true);
      if (mounted) Navigator.pushReplacementNamed(context, '/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final lp = context.watch<LangProvider>();
    return Scaffold(
      body: SafeArea(child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(key:_form, child: Column(
          crossAxisAlignment:CrossAxisAlignment.start,
          children:[
            const SizedBox(height:32),
            Center(child:Column(children:[
              Container(width:80,height:80,
                decoration:BoxDecoration(color:C.primary,borderRadius:BorderRadius.circular(20),
                  boxShadow:[BoxShadow(color:C.primary.withOpacity(.3),blurRadius:16)]),
                child:const Center(child:Icon(Icons.local_hospital, size: 40, color: Colors.white))),
              const SizedBox(height:20),
              Text(lp.t('login'),style:const TextStyle(fontSize:24,fontWeight:FontWeight.bold,color:C.dark)),
              const SizedBox(height:6),
              const Text('Entrez votre identifiant unique — sans mot de passe',
                  style:TextStyle(color:C.grey,fontSize:13), textAlign: TextAlign.center),
            ])),
            const SizedBox(height:32),

            if (_error != null)
              Container(padding:const EdgeInsets.all(12),margin:const EdgeInsets.only(bottom:16),
                decoration:BoxDecoration(color:C.danger.withOpacity(.1),borderRadius:BorderRadius.circular(10),border:Border.all(color:C.danger.withOpacity(.4))),
                child:Row(children:[const Icon(Icons.error_outline,color:C.danger,size:18),const SizedBox(width:8),
                  Expanded(child:Text(_error!,style:const TextStyle(color:C.danger,fontSize:13)))])),

            TextFormField(
              controller:_idC,
              keyboardType:TextInputType.emailAddress,
              decoration:const InputDecoration(
                labelText:'Identifiant (email ou code patient)',
                hintText:'ex: jean.dupont@email.com ou CM-0042',
                prefixIcon:Icon(Icons.badge_outlined)),
              validator:(v) => (v==null||v.isEmpty) ? 'Identifiant requis' : null),
            const SizedBox(height:24),

            SizedBox(width:double.infinity,
              child:ElevatedButton(onPressed:_loading?null:_login,
                child:_loading
                    ? const SizedBox(width:20,height:20,child:CircularProgressIndicator(color:Colors.white,strokeWidth:2))
                    : const Text('Se connecter'))),
            const SizedBox(height:16),

            SizedBox(width:double.infinity,
              child:OutlinedButton.icon(
                onPressed:_doctorAccess,
                icon:const Icon(Icons.local_hospital_outlined),
                label:const Text('Accès Médecin — Dossier patient'),
                style:OutlinedButton.styleFrom(
                  side:const BorderSide(color:C.secondary),
                  foregroundColor:C.secondary,
                  padding:const EdgeInsets.symmetric(vertical:14)))),
            const SizedBox(height:20),

            Row(mainAxisAlignment:MainAxisAlignment.center,children:[
              Text(lp.t('no_account'),style:const TextStyle(color:C.grey)),
              TextButton(onPressed:()=>Navigator.pushNamed(context,'/register'),
                child:Text(lp.t('sign_up'))),
            ]),
            const SizedBox(height:12),
            Center(child:TextButton.icon(
              onPressed:()=>showLanguageSheet(context),
              icon:const Icon(Icons.language,size:18),
              label:Text(lp.t('change_language'),style:const TextStyle(fontSize:13)))),
            const SizedBox(height:20),
            Container(padding:const EdgeInsets.all(12),
              decoration:BoxDecoration(color:C.warning.withOpacity(.08),borderRadius:BorderRadius.circular(10),border:Border.all(color:C.warning.withOpacity(.3))),
              child:Row(children:[const Icon(Icons.warning_amber_outlined, size: 16, color: C.warning),const SizedBox(width:8),
                Expanded(child:Text(lp.t('disclaimer_short'),style:const TextStyle(fontSize:12,color:C.grey)))])),
          ])))),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// REGISTER SCREEN — avec date de naissance + âge auto
// ════════════════════════════════════════════════════════════════
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterState();
}

class _RegisterState extends State<RegisterScreen> {
  final _form   = GlobalKey<FormState>();
  final _fnC    = TextEditingController();
  final _lnC    = TextEditingController();
  final _emailC = TextEditingController();
  final _phoneC = TextEditingController();
  final _cityC  = TextEditingController();
  String    _gender  = 'M';
  String    _region  = 'Centre';
  DateTime? _birth;
  int?      _age;
  int       _step    = 0;
  bool      _loading = false;
  String?   _error;

  final _regions = ['Adamaoua','Centre','Est','Extrême-Nord','Littoral','Nord','Nord-Ouest','Ouest','Sud','Sud-Ouest'];

  int _calcAge(DateTime d) {
    final t = DateTime.now();
    int a = t.year - d.year;
    if (t.month < d.month || (t.month == d.month && t.day < d.day)) a--;
    return a;
  }

  Future<void> _pickDate(LangProvider lp) async {
    final picked = await showDatePicker(
      context:context,
      initialDate:DateTime(1995,1,1),
      firstDate:DateTime(1900),
      lastDate:DateTime.now(),
      helpText:lp.t('date_of_birth'),
      cancelText:lp.t('cancel'),
      confirmText:lp.t('ok'));
    if (picked != null) setState(() { _birth=picked; _age=_calcAge(picked); });
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (_birth == null) { setState(() => _error='Date de naissance requise'); return; }
    setState(() { _loading=true; _error=null; });
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = _emailC.text.trim().toLowerCase();
      await prefs.setString('token', 'token_${id.hashCode}');
      await prefs.setString('user_email', id);
      await prefs.setString('user_name', '${_fnC.text} ${_lnC.text}');
      if (_age != null) await prefs.setInt('user_age', _age!);
      await prefs.setString('user_gender', _gender);
      await prefs.setString('user_region', _region);
      await prefs.setString('user_city', _cityC.text);
      await prefs.setString('user_birth', '${_birth!.day}/${_birth!.month}/${_birth!.year}');
      await prefs.setBool('is_doctor_view', false);
      if (mounted) Navigator.pushReplacementNamed(context, '/home');
    } catch (e) { setState(() => _error=e.toString()); }
    finally { if (mounted) setState(() => _loading=false); }
  }

  @override
  Widget build(BuildContext context) {
    final lp = context.watch<LangProvider>();
    return Scaffold(
      appBar:AppBar(title:Text(lp.t('register')),leading:const BackButton(),
        actions:[TextButton.icon(
          onPressed:()=>showLanguageSheet(context),
          icon:Text(kLanguageNames[lp.lang]?['flag']??'',style:const TextStyle(fontSize:18)),
          label:Text(lp.lang.toUpperCase(),style:const TextStyle(fontWeight:FontWeight.bold,color:C.primary)))]),
      body:SafeArea(child:SingleChildScrollView(
        padding:const EdgeInsets.all(24),
        child:Form(key:_form, child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(mainAxisAlignment:MainAxisAlignment.center,
            children:List.generate(2,(i)=>AnimatedContainer(
              duration:const Duration(milliseconds:250),
              margin:const EdgeInsets.symmetric(horizontal:4),
              width:i==_step?28:8,height:8,
              decoration:BoxDecoration(color:i==_step?C.primary:C.border,borderRadius:BorderRadius.circular(4))))),
          const SizedBox(height:20),
          if (_error!=null) Container(padding:const EdgeInsets.all(12),margin:const EdgeInsets.only(bottom:12),
            decoration:BoxDecoration(color:C.danger.withOpacity(.1),borderRadius:BorderRadius.circular(10)),
            child:Text(_error!,style:const TextStyle(color:C.danger,fontSize:13))),

          if (_step==0)...[
            Text(lp.t('step_personal'),style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold,color:C.dark)),
            const SizedBox(height:16),
            _tf(_fnC, lp.t('first_name'), Icons.person_outline, lp),
            const SizedBox(height:12),
            _tf(_lnC, lp.t('last_name'),  Icons.person_outline, lp),
            const SizedBox(height:12),
            _tf(_emailC, lp.t('email'), Icons.email_outlined, lp, email:true),
            const SizedBox(height:12),
            _tf(_phoneC, lp.t('phone'), Icons.phone_outlined, lp, req:false),
            const SizedBox(height:14),

            Text(lp.t('date_of_birth'),style:const TextStyle(fontWeight:FontWeight.w600,color:C.dark,fontSize:13)),
            const SizedBox(height:8),
            GestureDetector(
              onTap:()=>_pickDate(lp),
              child:Container(width:double.infinity,padding:const EdgeInsets.all(14),
                decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(12),
                  border:Border.all(color:_birth!=null?C.primary:C.border,width:_birth!=null?2:1)),
                child:Row(children:[
                  Icon(Icons.calendar_today_outlined,color:_birth!=null?C.primary:C.grey,size:20),
                  const SizedBox(width:12),
                  Expanded(child:_birth==null
                      ? Text(lp.t('date_of_birth'),style:const TextStyle(color:C.grey))
                      : Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                          Text('${_birth!.day.toString().padLeft(2,'0')}/${_birth!.month.toString().padLeft(2,'0')}/${_birth!.year}',
                              style:const TextStyle(color:C.dark,fontWeight:FontWeight.w500)),
                          if (_age!=null)
                            Text('→ $_age ${lp.t("age_years")} — calculé automatiquement',
                                style:const TextStyle(color:C.secondary,fontSize:12,fontWeight:FontWeight.w600)),
                        ])),
                  if (_birth!=null) const Icon(Icons.check_circle,color:C.secondary,size:20),
                ]))),
            const SizedBox(height:14),

            Text(lp.t('gender'),style:const TextStyle(fontWeight:FontWeight.w600,color:C.dark)),
            const SizedBox(height:8),
            Row(children:[
              _radioTile(lp.t('male'),'M'),
              const SizedBox(width:12),
              _radioTile(lp.t('female'),'F'),
            ]),
            const SizedBox(height:24),
            SizedBox(width:double.infinity,
              child:ElevatedButton(onPressed:()=>setState(()=>_step=1),
                child:Text('${lp.t("continue")} →'))),
          ],

          if (_step==1)...[
            Text(lp.t('step_security'),style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold,color:C.dark)),
            const SizedBox(height:16),
            _tf(_cityC, lp.t('city'), Icons.location_city_outlined, lp, req:false),
            const SizedBox(height:12),
            DropdownButtonFormField<String>(
              value:_region,
              decoration:InputDecoration(labelText:lp.t('region'),prefixIcon:const Icon(Icons.map_outlined)),
              items:_regions.map((r)=>DropdownMenuItem(value:r,child:Text(r))).toList(),
              onChanged:(v)=>setState(()=>_region=v!)),
            const SizedBox(height:20),
            Container(padding:const EdgeInsets.all(14),
              decoration:BoxDecoration(color:C.secondary.withOpacity(.08),borderRadius:BorderRadius.circular(12),border:Border.all(color:C.secondary.withOpacity(.3))),
              child: const Row(children: [
                Icon(Icons.info_outline, color: C.secondary, size: 18),
                SizedBox(width: 8),
                Expanded(child: Text(
                  'Pas de mot de passe nécessaire ! Votre email servira d\'identifiant unique pour vous connecter.',
                  style: TextStyle(fontSize: 12, color: C.secondary))),
              ])),
            const SizedBox(height:12),
            Container(padding:const EdgeInsets.all(14),
              decoration:BoxDecoration(color:C.warning.withOpacity(.08),borderRadius:BorderRadius.circular(12),border:Border.all(color:C.warning.withOpacity(.3))),
              child:Text(lp.t('disclaimer_short'),style:const TextStyle(fontSize:12,color:C.grey))),
            const SizedBox(height:20),
            Row(children:[
              Expanded(child:OutlinedButton(onPressed:()=>setState(()=>_step=0),child:Text('← ${lp.t("back")}'))),
              const SizedBox(width:12),
              Expanded(flex:2,child:ElevatedButton(onPressed:_loading?null:_submit,
                child:_loading
                    ? const SizedBox(width:20,height:20,child:CircularProgressIndicator(color:Colors.white,strokeWidth:2))
                    : Text(lp.t('sign_up')))),
            ]),
          ],

          const SizedBox(height:16),
          Row(mainAxisAlignment:MainAxisAlignment.center,children:[
            Text(lp.t('has_account'),style:const TextStyle(color:C.grey)),
            TextButton(onPressed:()=>Navigator.pushReplacementNamed(context,'/login'),
              child:Text(lp.t('sign_in'))),
          ]),
        ])))),
    );
  }

  Widget _tf(TextEditingController c, String label, IconData icon, LangProvider lp,
      {bool email=false,bool req=true}) =>
    TextFormField(controller:c,
      keyboardType:email?TextInputType.emailAddress:TextInputType.text,
      decoration:InputDecoration(labelText:label,prefixIcon:Icon(icon)),
      validator:req?(v)=>(v==null||v.isEmpty)?lp.t('required_field'):null:null);

  Widget _radioTile(String label, String val) => Expanded(child:GestureDetector(
    onTap:()=>setState(()=>_gender=val),
    child:Container(padding:const EdgeInsets.symmetric(vertical:12,horizontal:14),
      decoration:BoxDecoration(
        color:_gender==val?C.primary.withOpacity(.1):Colors.white,
        borderRadius:BorderRadius.circular(12),
        border:Border.all(color:_gender==val?C.primary:C.border,width:1.5)),
      child:Row(children:[
        Icon(_gender==val?Icons.radio_button_checked:Icons.radio_button_off,
          color:_gender==val?C.primary:C.grey,size:18),
        const SizedBox(width:8),
        Text(label,style:TextStyle(color:_gender==val?C.primary:C.dark,fontWeight:FontWeight.w500)),
      ]))));
}
