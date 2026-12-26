// Versi 4: lobi kekal di padang; semasa bermain, latar ikut tempat pengembaraan.
const TEMPAT={hutan:['bab2_hutan','Hutan Rimba',2],salji:['latar_salji','Bukit Berangin',3],pasir:['bab3_padang_pasir','Padang Pasir',4],gunung:['bab2_gunung','Gunung Berapi',5]};
const LATAR={kuiz:'latar_petir',bos:'latar_petir',akhir:'latar_pengembaraan'};
// Tebing batu supaya pemain berpijak semasa lawan bos.
const TEBING='<svg class="a" style="left:0;top:236px" width="480" height="130" viewBox="0 0 480 130"><path d="M0 22 L60 12 L190 18 L330 10 L452 20 L474 40 L440 72 L396 84 L352 112 L230 130 L0 130Z" fill="#4A4660" stroke="#1B2440" stroke-width="3"/><path d="M0 22 L60 12 L190 18 L330 10 L452 20 L474 40 L400 58 L250 62 L110 56 L0 64Z" fill="#7C7896"/><path d="M60 84 L96 70 M210 92 L232 74 M330 84 L346 66" stroke="#1B2440" stroke-width="3" fill="none"/></svg>';
const BAIKI={bos:h=>h.replace('<img class="a"',TEBING+'<img class="a"'),
 akhir:h=>h.replace('left:0;width:530px;top:12px;text-align:center','left:105px;width:320px;top:12px;text-align:center;background:#FFFDF6;border:3px solid var(--d);border-radius:18px;padding:2px 0 6px;box-shadow:0 4px 0 var(--d)')};
