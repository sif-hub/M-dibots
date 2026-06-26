import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../main.dart';
import '../config/lang_provider.dart';
import '../services/api_service.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryState();
}

class _HistoryState extends State<HistoryScreen> {
  List<dynamic> _history = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await ApiService.getAnalysisHistory();
      if (mounted) setState(() { _history = data; _loading = false; });
    } catch (_) {
      //  Pas de backend disponible: l'historique reste vide tant que
      // l'utilisateur n'a réalisé aucune analyse. Aucune donnée fictive.
      if (mounted) setState(() {
        _loading = false;
        _history = [];
      });
    }
  }

  Color  _sc(String? s) => switch(s){'critical'=>C.danger,'high'=>const Color(0xFFE67E22),'moderate'=>C.warning,_=>C.secondary};
  String _sl(String? s, LangProvider lp) => switch(s){'critical'=>lp.t('severity_critical'),'high'=>lp.t('severity_high'),'moderate'=>lp.t('severity_moderate'),_=>lp.t('severity_low')};
  String _fmt(String? dt) => dt?.split('T').first ?? '';

  @override
  Widget build(BuildContext context) {
    final lp = context.watch<LangProvider>();
    final severe = _history.where((h)=>h['severity_level']=='high'||h['severity_level']=='critical').length;
    return Scaffold(
      appBar: AppBar(
        title: Text(lp.t('history_title')),
        leading: const BackButton(),
        actions: [IconButton(icon:const Icon(Icons.refresh),onPressed:_load)],
      ),
      body: Column(children: [
        // Stats
        Container(color:Colors.white,padding:const EdgeInsets.all(16),
          child:Row(children:[
            _stat('${_history.length}', lp.t('total'),    C.primary),
            _stat('$severe',            lp.t('severe'),   C.danger),
            _stat(_history.isEmpty?'—':_fmt(_history.last['created_at'] as String?).split('-').reversed.take(2).toList().reversed.join('/'),
              lp.t('first_date'), C.grey),
          ])),
        const Divider(height:1),
        Expanded(
          child: _loading
              ? const Center(child:CircularProgressIndicator())
              : _history.isEmpty
                  ? _empty(lp)
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _history.length,
                        separatorBuilder:(_,__)=>const SizedBox(height:8),
                        itemBuilder: (_,i) {
                          final h   = _history[i] as Map;
                          final sev = h['severity_level'] as String?;
                          final col = _sc(sev);
                          final pct = (h['top_pct'] as num?)?.toInt() ?? 0;
                          final syms= (h['symptoms_json'] as List?)?.length ?? 0;
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(14),border:Border.all(color:C.border)),
                            child: Row(children:[
                              Container(width:52,height:52,decoration:BoxDecoration(color:col.withOpacity(.1),shape:BoxShape.circle),
                                child:Center(child:Text('$pct%',style:TextStyle(color:col,fontWeight:FontWeight.bold,fontSize:13)))),
                              const SizedBox(width:14),
                              Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                                Text(h['top_disease'] as String? ?? '—',style:const TextStyle(fontWeight:FontWeight.bold,fontSize:14,color:C.dark)),
                                const SizedBox(height:4),
                                Row(children:[
                                  const Icon(Icons.calendar_today_outlined,size:11,color:C.grey),const SizedBox(width:4),
                                  Text(_fmt(h['created_at'] as String?),style:const TextStyle(fontSize:11,color:C.grey)),
                                  const SizedBox(width:12),
                                  const Icon(Icons.list_alt_outlined,size:11,color:C.grey),const SizedBox(width:4),
                                  Text('$syms sym.',style:const TextStyle(fontSize:11,color:C.grey)),
                                ]),
                              ])),
                              Column(crossAxisAlignment:CrossAxisAlignment.end,children:[
                                Container(padding:const EdgeInsets.symmetric(horizontal:8,vertical:4),
                                  decoration:BoxDecoration(color:col.withOpacity(.1),borderRadius:BorderRadius.circular(8)),
                                  child:Text(_sl(sev,lp),style:TextStyle(fontSize:11,color:col,fontWeight:FontWeight.w600))),
                                const SizedBox(height:6),
                                const Icon(Icons.chevron_right,color:C.grey,size:20),
                              ]),
                            ]),
                          );
                        },
                      ),
                    ),
        ),
      ]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: ()=>Navigator.pushNamed(context,'/symptoms'),
        backgroundColor: C.secondary,
        icon: const Icon(Icons.add,color:Colors.white),
        label: Text(lp.t('new_analysis'),style:const TextStyle(color:Colors.white)),
      ),
    );
  }

  Widget _stat(String val, String label, Color color) => Expanded(
    child: Container(margin:const EdgeInsets.symmetric(horizontal:4),padding:const EdgeInsets.symmetric(vertical:10),
      decoration:BoxDecoration(color:color.withOpacity(.08),borderRadius:BorderRadius.circular(10)),
      child:Column(children:[
        Text(val,style:TextStyle(fontSize:18,fontWeight:FontWeight.bold,color:color)),
        Text(label,style:const TextStyle(fontSize:11,color:C.grey),textAlign:TextAlign.center),
      ])));

  Widget _empty(LangProvider lp) => Center(child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
    const Icon(Icons.history, size: 60, color: C.grey), const SizedBox(height:16),
    Text(lp.t('no_history'),style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold,color:C.dark)),
    const SizedBox(height:8),
    Text(lp.t('start_first'),style:const TextStyle(color:C.grey)),
  ]));
}
