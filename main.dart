import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';

void main() async { WidgetsFlutterBinding.ensureInitialized(); runApp(const App()); }
class App extends StatelessWidget {
 const App({super.key});
 @override Widget build(BuildContext context)=>MaterialApp(title:'Absensi & Iuran Pedagang',debugShowCheckedModeBanner:false,
 theme:ThemeData(colorScheme:ColorScheme.fromSeed(seedColor:const Color(0xff174a70)),useMaterial3:true),home:const Home());
}
class Trader {
 String id,name,stall;
 Trader(this.id,this.name,this.stall);
 Map<String,dynamic> toJson()=>{'id':id,'name':name,'stall':stall};
 factory Trader.fromJson(Map<String,dynamic> j)=>Trader(j['id'],j['name'],j['stall']??'');
}
class Entry {
 String status; bool lamp; int paid;
 Entry({this.status='Hadir',this.lamp=false,this.paid=0});
 int get fee=>status=='Libur'?0:(lamp?15000:10000);
 Map<String,dynamic> toJson()=>{'status':status,'lamp':lamp,'paid':paid};
 factory Entry.fromJson(Map<String,dynamic> j)=>Entry(status:j['status']??'Hadir',lamp:j['lamp']??false,paid:j['paid']??0);
}
class Home extends StatefulWidget { const Home({super.key}); @override State<Home> createState()=>_HomeState(); }
class _HomeState extends State<Home> {
 List<Trader> traders=[]; Map<String,Entry> entries={}; DateTime date=DateTime.now(); bool ready=false;
 String get day=>'${date.year}-${date.month.toString().padLeft(2,'0')}-${date.day.toString().padLeft(2,'0')}';
 String key(Trader t)=>'$day|${t.id}';
 Entry e(Trader t)=>entries.putIfAbsent(key(t),()=>Entry());
 String money(int n)=>'Rp${n.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'),(m)=>'${m[1]}.')}';
 int get due=>traders.fold(0,(s,t)=>s+e(t).fee);
 int get paid=>traders.fold(0,(s,t)=>s+e(t).paid);
 int get present=>traders.where((t)=>e(t).status=='Hadir').length;
 @override void initState(){super.initState();load();}
 Future<void> load() async {
  final p=await SharedPreferences.getInstance();
  final a=p.getString('traders'),b=p.getString('entries');
  if(a!=null) traders=(jsonDecode(a) as List).map((x)=>Trader.fromJson(Map<String,dynamic>.from(x))).toList();
  if(b!=null) entries=Map<String,dynamic>.from(jsonDecode(b)).map((k,v)=>MapEntry(k,Entry.fromJson(Map<String,dynamic>.from(v))));
  setState(()=>ready=true);
 }
 Future<void> save() async {final p=await SharedPreferences.getInstance();await p.setString('traders',jsonEncode(traders.map((t)=>t.toJson()).toList()));await p.setString('entries',jsonEncode(entries.map((k,v)=>MapEntry(k,v.toJson()))));}
 Future<void> add() async {
  final n=TextEditingController(),s=TextEditingController();
  final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('Tambah pedagang'),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:n,decoration:const InputDecoration(labelText:'Nama pedagang')),TextField(controller:s,decoration:const InputDecoration(labelText:'Nomor/nama lapak'))]),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Batal')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Simpan')]));
  if(ok==true&&n.text.trim().isNotEmpty){setState(()=>traders.add(Trader(DateTime.now().microsecondsSinceEpoch.toString(),n.text.trim(),s.text.trim())));await save();}
 }
 Future<void> chooseDate() async {final d=await showDatePicker(context:context,initialDate:date,firstDate:DateTime(2020),lastDate:DateTime(2100));if(d!=null)setState(()=>date=d);}
 Future<void> pay(Trader t) async {
  final c=TextEditingController(text:e(t).paid.toString());
  final v=await showDialog<int>(context:context,builder:(ctx)=>AlertDialog(title:Text('Pembayaran ${t.name}'),content:TextField(controller:c,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Jumlah dibayar (Rp)')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Batal')),FilledButton(onPressed:()=>Navigator.pop(ctx,int.tryParse(c.text)),child:const Text('Simpan'))]));
  if(v!=null&&v>=0){setState(()=>e(t).paid=v);await save();}
 }
 Future<void> export() async {
  final out=StringBuffer('Tanggal,Nama Pedagang,Lapak,Status,Lampu,Iuran,Terbayar,Tunggakan\n');
  for(final t in traders){final a=e(t);out.writeln('$day,"${t.name.replaceAll('"','""')}","${t.stall.replaceAll('"','""')}",${a.status},${a.status=="Libur"?"-":a.lamp?"Ya":"Tidak"},${a.fee},${a.paid},${(a.fee-a.paid).clamp(0,999999999)}');}
  final f=File('${Directory.systemTemp.path}/rekap_$day.csv');await f.writeAsString('\uFEFF$out');await Share.shareXFiles([XFile(f.path)],text:'Rekap iuran $day');
 }
 @override Widget build(BuildContext context){
  if(!ready)return const Scaffold(body:Center(child:CircularProgressIndicator()));
  return Scaffold(appBar:AppBar(title:const Text('Absensi & Iuran Pedagang'),actions:[IconButton(onPressed:export,icon:const Icon(Icons.file_download),tooltip:'Export Excel/CSV')]),
  floatingActionButton:FloatingActionButton.extended(onPressed:add,icon:const Icon(Icons.person_add),label:const Text('Tambah Pedagang')),
  body:Column(children:[
   Card(margin:const EdgeInsets.all(12),child:Padding(padding:const EdgeInsets.all(14),child:Column(children:[
    Row(children:[const Icon(Icons.calendar_month),const SizedBox(width:8),Expanded(child:Text(day,style:Theme.of(context).textTheme.titleMedium)),OutlinedButton(onPressed:chooseDate,child:const Text('Pilih tanggal'))]),
    const SizedBox(height:12),Row(children:[stat('Hadir','$present/${traders.length}'),stat('Tagihan',money(due)),stat('Dibayar',money(paid))])
   ]))),
   const Padding(padding:EdgeInsets.all(8),child:Text('Hadir + lampu Rp15.000 • Hadir tanpa lampu Rp10.000 • Libur Rp0')),
   Expanded(child:traders.isEmpty?const Center(child:Text('Belum ada pedagang.\nTekan Tambah Pedagang untuk mulai.',textAlign:TextAlign.center)):ListView.builder(padding:const EdgeInsets.only(bottom:90),itemCount:traders.length,itemBuilder:(ctx,i){
    final t=traders[i],a=e(t);final left=(a.fee-a.paid).clamp(0,999999999);
    return Card(margin:const EdgeInsets.symmetric(horizontal:12,vertical:5),child:Padding(padding:const EdgeInsets.all(12),child:Column(children:[
     Row(children:[CircleAvatar(child:Text(t.name[0].toUpperCase())),const SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(t.name,style:const TextStyle(fontWeight:FontWeight.bold)),if(t.stall.isNotEmpty)Text('Lapak ${t.stall}')])) ,PopupMenuButton(onSelected:(v)async{if(v=='del'){setState(()=>traders.remove(t));await save();}},itemBuilder:(_)=>const[PopupMenuItem(value:'del',child:Text('Hapus pedagang'))])]),
     Row(children:[const Text('Absensi'),const Spacer(),ChoiceChip(label:const Text('Hadir'),selected:a.status=='Hadir',onSelected:(_)async{setState(()=>a.status='Hadir');await save();}),const SizedBox(width:5),ChoiceChip(label:const Text('Libur'),selected:a.status=='Libur',onSelected:(_)async{setState(() { a.status='Libur'; a.lamp=false; });await save();})]),
     if(a.status=='Hadir')SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Menggunakan lampu'),subtitle:Text(a.lamp?'Iuran Rp15.000':'Iuran Rp10.000'),value:a.lamp,onChanged:(v)async{setState(()=>a.lamp=v);await save();})
     else const ListTile(contentPadding:EdgeInsets.zero,title:Text('Libur — tidak wajib iuran'),trailing:Text('Rp0')),
     const Divider(),Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Tagihan ${money(a.fee)}',style:const TextStyle(fontWeight:FontWeight.bold)),Text('Terbayar ${money(a.paid)}'),Text('Sisa ${money(left)}',style:TextStyle(color:left>0?Colors.red:Colors.green,fontWeight:FontWeight.bold))])),FilledButton.tonal(onPressed:()=>pay(t),child:const Text('Catat Bayar'))])
    ])));
   }))
  ]));
 }
 Widget stat(String label,String val)=>Expanded(child:Column(children:[Text(val,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:13),textAlign:TextAlign.center),Text(label,style:const TextStyle(fontSize:11))]));
}
