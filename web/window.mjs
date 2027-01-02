// Runs in a dedicated module worker. No main-thread geometry inflation.
async function inflate(b){
  return new Response(new Blob([b]).stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer()
}
async function packet(row, payload){
  const src=new Uint8Array(await inflate(payload))
  if(src.length!==row[6] || src.length%4) throw Error('Invalid packet length')
  const out=new Uint8Array(src.length), n=src.length/4
  for(let i=0,k=0;i<n;i++,k+=4){
    out[k]=src[i];out[k+1]=src[n+i];out[k+2]=src[2*n+i];out[k+3]=src[3*n+i]
  }
  return out
}
function distance([,a,b,c,d],x,z){
  return Math.hypot(Math.max(0,a-x,x-c),Math.max(0,b-z,z-d))
}
const radii={boulevard:1110,roads:780,walk:570,kerb:410,parks:860,people:270,routes:540,ledges:340,physics:260,curb:320,facades:300,details:540,mesh:690,ground:1300}
// Read the same per-cell offsets as the Godot packet reader. Fetch each
// shared shape once across overlapping visual and collision packets.
const shells34={"physics":{"11":"71297cabed3183b27290e4d8","18":"61a654d1a5aef62f2638954a","19":"76c15a09a6bb36d03d081e54","27":"238d221cfb840c76e68d0276","33":"a551be59b559ee5d1bb9fb68","39":"3ad9edca32a6e09abfca8639","44":"e4be40ce12cdceed298632be","59":"126f2ee2c1027f2f929177a4","89":"49663c643ae7e247559b5218","91":"578727ec0426426b32abfc71","97":"7e32a70c992d80ce6e3d3816","99":"cb5b7843fdd15f2c972d3397","119":"b55ff244f679a355016561c1","136":"40308542a53f7cf13be891a0","144":"5cdd55d503e64c7a8b592d9e","150":"5cdd55d503e64c7a8b592d9e","152":"d1b94909a3d88a15186df66f","200":"750099a697369ab9cb84f0a3","223":"da1e2ab7b22b5125467e30c1","228":"6b839d4bcd9e9e8f68c6950a","238":"c2d07caf6e86d1e8129297ce","246":"0d2ab28a2daa6ab28ba5b3eb","256":"d1b94909a3d88a15186df66f","259":"bf5eef2a24b9a802fbe82421","260":"7415eddd76faa678d4c24ac4","339":"866cc14f26906cb05f7fef2a","353":"f05e9428a4d377c1fe4e252a","355":"a520dc490328b5ca324e1815","435":"2bb80625a3d1b36a0b2ac8b4","439":"2cf314d8401224f82bf5b242","445":"76c15a09a6bb36d03d081e54","449":"e1a23360d3b8421ab466bc56","457":"940d5ac183c05dff3b8584b6","483":"672e39781c23cffbfa425774","486":"409c7dd2333dd3588930c2dd","492":"7a1a3cfd80c366c6c3662182","493":"5d671397c9e366a7ed75536d","496":"4d949026db869c3eaa38708b","535":"d65d8b8e8fd988e1c2b9d262","539":"f6ac4ff941cfbc9619fdbc2f","542":"926a6df83ed5d3de22ba2820","546":"4ad8aae6030a563af78cd061","556":"d1b94909a3d88a15186df66f","560":"ab50096adb68ed0afe83d198","564":"88ce3c5fc27319185304d240","565":"5f87fd9bfecb4ce44491cafa","583":"56ff6df6d6dfb0cd863c7a1b","585":"39dcb085fb8cff2fe7f419f0","598":"c04c9be8e861e2350bafa88f","601":"653a972e86b3c0dae3dec6b2","608":"8312c662e987f961f895ffe5","613":"19d948695eb5a58fdd2a7af2","621":"5cdd55d503e64c7a8b592d9e","652":"b55ff244f679a355016561c1","653":"7141c64371a4baf178110f37","1089":"5cdd55d503e64c7a8b592d9e","1365":"e78cff47347a89de2453229e","1511":"5cdd55d503e64c7a8b592d9e","1964":"653a972e86b3c0dae3dec6b2","1967":"653a972e86b3c0dae3dec6b2","1968":"653a972e86b3c0dae3dec6b2","1969":"d1b94909a3d88a15186df66f","1970":"d1b94909a3d88a15186df66f","1971":"238d221cfb840c76e68d0276","1972":"ab50096adb68ed0afe83d198","1973":"5cdd55d503e64c7a8b592d9e","1974":"653a972e86b3c0dae3dec6b2","1975":"ab50096adb68ed0afe83d198","1976":"d1b94909a3d88a15186df66f","1977":"d1b94909a3d88a15186df66f","1979":"238d221cfb840c76e68d0276","1981":"653a972e86b3c0dae3dec6b2","1982":"5cdd55d503e64c7a8b592d9e","1983":"653a972e86b3c0dae3dec6b2","1984":"bd8e7de967c6b4e8b206a1b0","1985":"653a972e86b3c0dae3dec6b2","1986":"d1b94909a3d88a15186df66f","1987":"d1b94909a3d88a15186df66f","1988":"238d221cfb840c76e68d0276","1989":"5cdd55d503e64c7a8b592d9e","1990":"238d221cfb840c76e68d0276","1991":"653a972e86b3c0dae3dec6b2","2045":"d1b94909a3d88a15186df66f","2046":"054aae23a17c5143fddcdd3b","2048":"27b2f98442661d2862e7dbc7","2049":"c5de358c349aa0b75cd3291f","2051":"76c15a09a6bb36d03d081e54","2052":"de4e5b95ba9ebddd217f0731","2073":"3d1e57d6d4cbaca7d5e02bcd","2076":"1a096d6e0bc50261e3cdaaf1","2077":"3810f68918848aee3d4fa6a6","2078":"e78359ae9871f420677ad15e","2079":"d14c87b963d1aadf5bad38d4","2085":"c720f9c46c012af892de6219","2106":"0be21eef349a76db327c08fa","2108":"5cdd55d503e64c7a8b592d9e","2110":"238d221cfb840c76e68d0276","2121":"ab50096adb68ed0afe83d198","2124":"653a972e86b3c0dae3dec6b2","2125":"5cdd55d503e64c7a8b592d9e","2129":"5cdd55d503e64c7a8b592d9e","2132":"653a972e86b3c0dae3dec6b2","2133":"5cdd55d503e64c7a8b592d9e","2134":"d1b94909a3d88a15186df66f","2135":"238d221cfb840c76e68d0276","2137":"d1b94909a3d88a15186df66f","2138":"006cd185eedda9895bc185de","2139":"5cdd55d503e64c7a8b592d9e","2140":"653a972e86b3c0dae3dec6b2","2143":"653a972e86b3c0dae3dec6b2","2148":"238d221cfb840c76e68d0276","2150":"5cdd55d503e64c7a8b592d9e","2151":"09b601034de53912877dd836","2152":"1c8cdb7415743ad87b1e2aa1","2154":"653a972e86b3c0dae3dec6b2","2155":"5cdd55d503e64c7a8b592d9e","2156":"d1b94909a3d88a15186df66f","2159":"238d221cfb840c76e68d0276","2160":"ab50096adb68ed0afe83d198","2161":"76c15a09a6bb36d03d081e54","2162":"5cdd55d503e64c7a8b592d9e","2163":"ab50096adb68ed0afe83d198","2164":"76c15a09a6bb36d03d081e54","2170":"835a832dea0e6bd3a790fec5","2172":"8452ab0611cd82708149fd72","2179":"fb7e504fb194af6abd15e76d","2180":"15b78fc9dfed3989e38313e7","2183":"f55b1a9be18d3341f03b6569","2184":"1993b10ff0147e5ee4247178","2185":"95b4c9a0bd3643fdb9cf837a","2186":"52d17bf1f3094bc4408649c6","2187":"83146ed8d6332a24f158799d","2192":"6106580d232bb1b567f562cd","2193":"1dcec21d47d2192c6be847bc","2196":"615f995b36499e90d9893597","2197":"7002e556e757040ab396a256","2199":"88322a836c34a6c96f3159e6","2201":"942a8929fc6a078c87552731","2202":"ead76fcdc4f61aa3bf0fe4a6","2204":"1315bc8005f70b095fe70413","2205":"2cd5b63d0a32be6b48830ca1","2208":"973093553677f72a0ea077e2","2210":"562a361e393c928522761e3b","2213":"6988730f3cdde71bd6257cf1","2216":"1eb347f6f76e0f80893ce6e9","2217":"c2898ce5aa32d05962961b80","2220":"5fb6eb4a0889a1a923bd3cbb","2221":"0cdc138b25256dcc7ca7530c","2224":"8810a2f74568955d52900659","2225":"ab7fa09cafda2c481cdc544a","2230":"ae41c6bda475f8c4dd8d8d59","2232":"a6173d9ad2bde66e19091f64","2234":"010834cdb05c110431c8d1d3","2236":"653a972e86b3c0dae3dec6b2","2238":"af919660d80499c4d61cbc3a","2239":"653a972e86b3c0dae3dec6b2","2241":"df495a9af5b0e2bb77127799","2243":"b9977d5832cf495f401c1c8c","2247":"82da2831f5356228010e7325","2249":"63a67ecc940f5e80b15e0f54","2251":"418b43db83135f43b74b7d91","2252":"14cd4652acdca8363af6e345","2254":"b5fd2ffd93da8d81c8b0bda1","2255":"720719ae1124712d09870eb5","2256":"4a9fbf4a24546f7fd2bd6bd0","2257":"d0fa207b37688d3e79730584","2258":"e6769b00cd3d005221255940","2259":"63265e0b92b3620ac1eaabb1","2260":"73d2f44a07d68349012052f9","2261":"3804661a04fafb3ace901396","2262":"3155c697f4da8e413bcf7dbd","2263":"a754279cbcd2f5cd7be4a9ea","2264":"6f2f7f568715bd83d2501ad0","2265":"fdf33f25e8c5f0f9587b13ea","2267":"4b80f6aacbad864564fc8515","2269":"488a93cd1db0d3237e527640","2270":"5e3992b7a2a280bd29c6be8c","2271":"80fceab917c59da299cdbbb9","2273":"ff82426ba84045a94c2d7e74","2274":"db1e36ccac7c5707a3d308d0","2275":"275bee22cfe107a7a04ca9b8","2277":"3df66d459d20517ec8f90eb6","2279":"fc20339f2e0834c92af8a022","2280":"b0ae72791c9765bbde865547","2281":"590a8a13b94c5c2f3f62def6","2298":"291fecb605b0d4163aac01a7","2299":"e11d362c5cf22dd253165c3f","2300":"6a0ec33cf71b71d7a69f2057","2301":"d9d7ee359d3acb0858c78812","2305":"35776c446cbe32e26972bc24","2306":"bcaf4ca00a39b1b3c167b693","2309":"80df083966958405b34188ad","2314":"72f4025fe78ce65989657d77","2315":"130730463c3ae6b8321c8ada","2316":"d4abb91dd7463c982b32b309","2319":"fb491edea2e0826237d17de3","2322":"5902f24389527308b74a458b","2329":"238d221cfb840c76e68d0276","2330":"ab50096adb68ed0afe83d198","2331":"76c15a09a6bb36d03d081e54","2332":"62ad2903802738abcc82aa0b","2333":"76c15a09a6bb36d03d081e54","2334":"d1b94909a3d88a15186df66f","2335":"d1b94909a3d88a15186df66f","2336":"653a972e86b3c0dae3dec6b2","2337":"653a972e86b3c0dae3dec6b2","2338":"653a972e86b3c0dae3dec6b2","2339":"66fba93460da55ee27d1dc03","2343":"3f7819a19a99445411e61154","2344":"67b8eb1596665c3e8211d335","2345":"26c2e881abf7ddfe27720c8e","2348":"7af379a328e3f3010822c5f7","2349":"a9afa48b05cb03dc840c4cf2","2350":"f78dfcfdd80214c909d62dd7","2351":"f8d90da9c745439403a4056a","2352":"22cc50417bddf5b427c1d930","2353":"529d9b33a74c5bc6f2990941","2354":"cd6fe4e6feb4668a11ee2f24","2360":"7fc138458bd92ba4cd663281","2361":"4c91f800299af9fc82f34522","2363":"0225fa84922141591adbdba8","2364":"e23193e194d56410b481775b","2365":"f487e5504cba330675f17937","2367":"7a7e26da7f82e3692c5eabfc","2368":"a9c33aeef927bebf1457ca48","2371":"775a8da5aa87956efad8190d","2375":"d1b94909a3d88a15186df66f","2378":"653a972e86b3c0dae3dec6b2","2380":"d1b94909a3d88a15186df66f","2382":"653a972e86b3c0dae3dec6b2","2384":"d1b94909a3d88a15186df66f","2387":"b795b3f4e8edb2c3c135def4","2394":"7797e04ce0317da15aefdda0","2395":"8804db9e8903b1a0096f5656","2396":"653a972e86b3c0dae3dec6b2","2397":"5cdd55d503e64c7a8b592d9e","2400":"238d221cfb840c76e68d0276","2407":"5cdd55d503e64c7a8b592d9e","2411":"d1b94909a3d88a15186df66f","2414":"5cdd55d503e64c7a8b592d9e","2417":"238d221cfb840c76e68d0276","2418":"5cdd55d503e64c7a8b592d9e","2421":"ab50096adb68ed0afe83d198","2434":"5cdd55d503e64c7a8b592d9e","2450":"d1b94909a3d88a15186df66f","2454":"76c15a09a6bb36d03d081e54","2490":"5cdd55d503e64c7a8b592d9e","2506":"d1b94909a3d88a15186df66f","2615":"653a972e86b3c0dae3dec6b2","2630":"5cdd55d503e64c7a8b592d9e","2657":"ab50096adb68ed0afe83d198"},"facades":{"5":"ab50096adb68ed0afe83d198","13":"d1b94909a3d88a15186df66f","37":"e1b9badcec5114222dd0535e","41":"ab50096adb68ed0afe83d198","42":"5cdd55d503e64c7a8b592d9e","46":"238d221cfb840c76e68d0276","54":"d1b94909a3d88a15186df66f","55":"d1b94909a3d88a15186df66f","56":"6f7779590ca60a853e1ed5dd","80":"d1b94909a3d88a15186df66f","86":"d1b94909a3d88a15186df66f","120":"ab50096adb68ed0afe83d198","121":"653a972e86b3c0dae3dec6b2","134":"653a972e86b3c0dae3dec6b2","135":"d1b94909a3d88a15186df66f","140":"ab50096adb68ed0afe83d198","156":"238d221cfb840c76e68d0276","160":"653a972e86b3c0dae3dec6b2","171":"5cdd55d503e64c7a8b592d9e","193":"d1b94909a3d88a15186df66f","234":"b11e5f8641cea3b91d9994be","239":"d1b94909a3d88a15186df66f","242":"d1b94909a3d88a15186df66f","244":"d1b94909a3d88a15186df66f","305":"627738e0ca28426c1c39b7d5","309":"5cdd55d503e64c7a8b592d9e","311":"d835a18420e2e1adc2286786","331":"76c15a09a6bb36d03d081e54","342":"5cdd55d503e64c7a8b592d9e","345":"d1b94909a3d88a15186df66f","485":"d1b94909a3d88a15186df66f","504":"653a972e86b3c0dae3dec6b2","537":"ab50096adb68ed0afe83d198","558":"76c15a09a6bb36d03d081e54","578":"ab50096adb68ed0afe83d198","663":"653a972e86b3c0dae3dec6b2","672":"d1b94909a3d88a15186df66f","683":"653a972e86b3c0dae3dec6b2","723":"5cdd55d503e64c7a8b592d9e","750":"ab50096adb68ed0afe83d198","756":"d1b94909a3d88a15186df66f","758":"5cdd55d503e64c7a8b592d9e","780":"ab50096adb68ed0afe83d198","785":"76c15a09a6bb36d03d081e54","787":"238d221cfb840c76e68d0276","796":"653a972e86b3c0dae3dec6b2","808":"5cdd55d503e64c7a8b592d9e","821":"d1b94909a3d88a15186df66f","831":"ab50096adb68ed0afe83d198","844":"c08098bb35b49d4f5a9ca5f4","855":"653a972e86b3c0dae3dec6b2","860":"653a972e86b3c0dae3dec6b2","868":"ab50096adb68ed0afe83d198","876":"5cdd55d503e64c7a8b592d9e","879":"6d783f30f0567710da50ca84","886":"21c70902fd48f17f844cc1d7","904":"cdfd04061b31c2c2f48e1d58"},"curb":{"18":"5cdd55d503e64c7a8b592d9e","24":"653a972e86b3c0dae3dec6b2","60":"b55ff244f679a355016561c1","76":"238d221cfb840c76e68d0276","120":"43289e13f2d2bd28fa4700ae","126":"b28cd2cc9fd6efc733c214a8","132":"597fc6a2bd86da8b90f1a99c","162":"5cdd55d503e64c7a8b592d9e","178":"bef809f35168888396597fe0","180":"5cdd55d503e64c7a8b592d9e","186":"6d5264e67a91357c196860aa","224":"653a972e86b3c0dae3dec6b2","248":"653a972e86b3c0dae3dec6b2","250":"238d221cfb840c76e68d0276","252":"5cdd55d503e64c7a8b592d9e","254":"c164a196afdfc71e5da3061f","294":"0439ecfd1226d28c44362730","296":"76c15a09a6bb36d03d081e54","298":"5cdd55d503e64c7a8b592d9e","323":"e1b0d2012881bf179ba439c8","325":"d1b94909a3d88a15186df66f","327":"d1b94909a3d88a15186df66f","331":"ab50096adb68ed0afe83d198","333":"238d221cfb840c76e68d0276","334":"db9f49efebfe3fa76274f924","340":"497b7f73ee3f967a26ff7fa4","350":"1d5ba9627c488a636b17be57","352":"5cdd55d503e64c7a8b592d9e","366":"80d0f077c6cb8a86f78cd9fc","370":"7b581b01917f5feadeee7846","388":"b3f737ec962f003b02d71586","400":"b55ff244f679a355016561c1","406":"1672298167a99227b37ea192","416":"b2665a5f75fd43d5c788c289","422":"76c15a09a6bb36d03d081e54","426":"238d221cfb840c76e68d0276","436":"37841cd3a054c1dd2b241e8e","442":"6e48c77a9bfd29cb393eb607","444":"6c7ce43e010853b50a829ab4","446":"38ac84a58c8986fb7e7b1d53","460":"e533122e9a78cfe7dc3472e9","496":"ab50096adb68ed0afe83d198","510":"238d221cfb840c76e68d0276","516":"238d221cfb840c76e68d0276","518":"278b764274947a43cb78a8b8","526":"76c15a09a6bb36d03d081e54","576":"4f1f655f2810a89ed46168e0","578":"66dc443a7ec692c122cf4917","582":"d1b94909a3d88a15186df66f","586":"60eff2ed9ff40eecbd740c15","594":"4906341e15675cc130b5639b","596":"4f588d93702e94b00b8be795","620":"11a3f32f4f309a9f200eced6","638":"2557296cefba94ea74e3e11c","670":"a4f5841324fbd6ecb3dfd960","674":"5cdd55d503e64c7a8b592d9e","734":"76c15a09a6bb36d03d081e54","866":"5cdd55d503e64c7a8b592d9e","874":"5cdd55d503e64c7a8b592d9e","878":"b37c0ae9f84929248e5ccbd7","880":"3f59b85fab730d18e09deefc","898":"238d221cfb840c76e68d0276","908":"76c15a09a6bb36d03d081e54","912":"76c15a09a6bb36d03d081e54","914":"9cb9da3a85f113446f3d8b7e","918":"5cdd55d503e64c7a8b592d9e","920":"ab50096adb68ed0afe83d198","922":"ee18ccf63434f525360a85b3","928":"76c15a09a6bb36d03d081e54","936":"5cdd55d503e64c7a8b592d9e","952":"1b7a04c8a87db9e87c3f617a","960":"2672f55b8f4409fd2799698d","966":"35024c79f37c9b90681ef17f","984":"cad48b670a22fe018b035bdf","1226":"653a972e86b3c0dae3dec6b2","1250":"f3b79e0b2ec8ebc990aca1a8","1270":"35018d7c0dc654f9d62a1cb2"}}
function needed34(kind,bytes){
 const bank=kind==='details'?'physics':kind
 if(!Object.hasOwn(shells34,bank))return []
 const ids=new Set(), u=new Uint32Array(bytes.buffer), f=new Float32Array(bytes.buffer)
 const step=kind==='physics'?7:kind==='details'?5:4
 let off=1+u[0]*step
 for(let i=1;i<1+u[0]*step;i+=step){
  const end=off+u[i+step-1]/4
  if(kind==='physics')off+=(u[i+2]+u[i+3])*9+u[i+4]*3
  for(;off<end;off+=bank==='facades'?12:8){
   const id=bank==='facades'?f[off+7]:bank==='curb'?2*f[off+5]+Number(f[off+6]===1):f[off+5]
   const file=shells34[bank][id]
   if(file)ids.add(file)
  }
  if(off!==end)throw Error('Invalid '+kind+' shape offsets')
 }
 return Array.from(ids)
}
// One queue across region, tile and shape requests. Reserve a slot for fresh
// metadata and keep scarce connections out of retry sleeps.
class FetchPool38 {
  busy=0
  queue=[]
  constructor(limit=6){this.limit=limit}
  run(signal,work,urgent=false){
    return new Promise((resolve,reject)=>{
      const abort=()=>{
        const i=this.queue.indexOf(start)
        if(i>=0)this.queue.splice(i,1)
        reject(signal.reason)
      }
      const start=()=>{
        signal?.removeEventListener('abort',abort)
        this.busy++
        Promise.resolve().then(work).then(resolve,reject).finally(()=>{
          this.busy--
          this.queue.shift()?.()
        })
      }
      if(signal?.aborted)return abort()
      if(this.busy<this.limit)return start()
      signal?.addEventListener('abort',abort,{once:true})
      if(urgent)this.queue.unshift(start)
      else this.queue.push(start)
    })
  }
}
function shape38(stream,file,signal){
 if(signal.aborted)return Promise.reject(signal.reason)
 if(stream.loaded34.has(file))return
 let entry=stream.pending34.get(file)
 if(!entry){
   const ctrl=new AbortController()
   entry={ctrl,refs:0}
   stream.pending34.set(file,entry)
   entry.promise=stream.get(file+'.bin',ctrl.signal).then(inflate).then(b=>{
     if(ctrl.signal.aborted||!entry.refs)return
     stream.emit({type:'shape34',file,data:new Uint8Array(b)},[b])
     stream.loaded34.add(file)
   }).finally(()=>{
     if(stream.pending34.get(file)===entry)stream.pending34.delete(file)
   })
 }
 entry.refs++
 return new Promise((resolve,reject)=>{
   let live=true
   function release(){
     if(!live)return
     live=false
     signal.removeEventListener('abort',abort)
     if(--entry.refs===0&&stream.pending34.get(file)===entry){
       stream.pending34.delete(file)
       entry.ctrl.abort()
     }
   }
   function abort(){release();reject(signal.reason)}
   signal.addEventListener('abort',abort,{once:true})
   entry.promise.then(v=>{release();resolve(v)},e=>{release();reject(e)})
 })
}
async function resolve34(stream,row,bytes,signal){
 const files=needed34(row[0],bytes)
 retain38(stream,row[5],files)
 stream.pending34??=new Map()
 stream.loaded34??=new Set()
 for(let j=0;j<files.length;j+=5){
   if(signal.aborted)return
   await Promise.all(files.slice(j,j+5).map(file=>shape38(stream,file,signal)))
 }
}
// Retain a small re-entry buffer. Acquire before the first await, including
// pages later in the batch. FIFO messages retire tiles before their shapes.
function retain38(s,id,files){
 if(!files.length)return
 s.owners38??=new Map()
 s.users38??=new Map()
 s.spare38??=new Set()
 s.owners38.set(id,files)
 for(const f of files){
  s.spare38.delete(f)
  s.users38.set(f,(s.users38.get(f)||0)+1)
 }
}
function release38(s,id){
 const files=s.owners38?.get(id)
 if(!files)return
 s.owners38.delete(id)
 for(const f of files){
  const n=s.users38.get(f)-1
  if(n){s.users38.set(f,n);continue}
  s.users38.delete(f)
  if(s.loaded34.has(f))s.spare38.add(f)
 }
 while(s.spare38.size>4){
  const file=s.spare38.values().next().value
  s.spare38.delete(file)
  s.loaded34.delete(file)
  s.emit({type:'retire38',file})
 }
}
export class WindowStream {
  constructor(base, emit){
    this.pool38=new FetchPool38()
    this.base=base
    this.emit=emit
    this.bytes=0
    this.requests=0
    this.resident=new Map()
    this.regions=new Map()
    this.windows38=new WeakMap()
    this.epoch=0
    this.active=new Map()
    this.jobs=[]
    this.reserved39=0
  }
  async get(name,signal){
    for(let attempt=0;;attempt++){
      try{
        const bytes=await this.pool38.run(signal,async()=>{
          const timeout=typeof AbortSignal.any==='function'&&typeof AbortSignal.timeout==='function'?AbortSignal.timeout(18000):null
          const response=await fetch(new URL(name,this.base),{cache:attempt?"reload":"default",signal:timeout&&signal?AbortSignal.any([signal,timeout]):timeout||signal})
          if(!response.ok){await response.body?.cancel();throw Error(name+' '+response.status)}
          const data=await response.arrayBuffer()
          // Check the existing content address before decoding. Retry corrupted
          // responses outside the HTTP cache. Gzip also verifies its trailer.
          if(globalThis.crypto?.subtle&&/^[0-9a-f]{24}\.(bin|idx)$/.test(name)){
            const hash=new Uint8Array(await crypto.subtle.digest('SHA-256',data))
            for(let i=0;i<12;i++)if(hash[i]!==parseInt(name.slice(i*2,i*2+2),16))throw Error('Damaged packet '+name)
          }
          return data
        },name.endsWith('.idx'))
        this.bytes+=bytes.byteLength
        this.requests++
        return bytes
      }catch(e){
        if(attempt>=2||signal?.aborted)throw e
        await new Promise(resolve=>{
          const finish=()=>{clearTimeout(timer);signal?.removeEventListener('abort',finish);resolve()}
          const timer=setTimeout(finish,120*(attempt+1))
          signal?.addEventListener('abort',finish,{once:true})
        })
      }
    }
  }
  nearby38(rows,points,boot,key){
    if(boot||!Array.isArray(rows)||rows.length<60)return rows
    const last=this.windows38.get(rows)
    if(last?.key===key)return last.rows
    const result=[]
    for(const row of rows){
      const r=radii[row[0]]
      if(r===undefined)continue
      for(const pt of points){
        const x=Math.floor(pt[0]/256)*256,z=Math.floor(pt[1]/256)*256
        if(row[1]<=x+256+r&&row[3]>=x-r&&row[2]<=z+256+r&&row[4]>=z-r){
          result.push(row);break
        }
      }
    }
    this.windows38.set(rows,{key,rows:result})
    return result
  }
  async move(x,z,vx=0,vz=0,portal=null,boot=false){
    const epoch=++this.epoch
    const lead=Math.min(3,360/Math.max(1,Math.hypot(vx,vz)))
    const points=[[x,z,0]]
    if(!boot){
      const dx=vx*lead, dz=vz*lead
      if(dx*dx+dz*dz>160*160)points.push([x+dx*.5,z+dz*.5,75])
      if(dx||dz)points.push([x+dx,z+dz,150])
    }
    if(portal)points.push([...portal,120,true])
    const decode=b=>JSON.parse(new TextDecoder().decode(b))
    this.index??=this.get('39aa1323f0f23c25ac6f1c12.bin').then(decode).catch(e=>{this.index=null;throw e})
    const map=await this.index
    if(epoch!==this.epoch)return
    const keys=new Set()
    for(const [a,b] of points){
      const reach=boot==="horizon"?700:boot?160:1300
      for(let i=Math.floor((a-reach)/2048);i<=Math.floor((a+reach)/2048);i++)
        for(let j=Math.floor((b-reach)/2048);j<=Math.floor((b+reach)/2048);j++){
          const key=map[i+','+j]
          if(key)keys.add(key)
        }
    }
    for(const [key,v] of this.regions)if(!keys.has(key)){
      this.regions.delete(key)
      v.ctrl.abort()
    }
    for(const key of keys)if(!this.regions.has(key)){
      const ctrl=new AbortController()
      const promise=this.get(key+'.idx',ctrl.signal).then(inflate).then(decode).catch(e=>{
        if(ctrl.signal.aborted)return []
        if(this.regions.get(key)?.ctrl===ctrl)this.regions.delete(key)
        throw e
      })
      this.regions.set(key,{ctrl,promise})
    }
    const regions=await Promise.all([...keys].map(k=>this.regions.get(k).promise))
    if(epoch!==this.epoch)return
    const wanted=new Map()
    if(!boot && this.population){
      this.boulevards??=this.get('23f502942a1e73a03c44708e.bin').then(inflate).then(decode).catch(e=>{this.boulevards=null;console.warn('Retrying distant street life',e);return {}})
      const catalog=await this.boulevards
      if(epoch!==this.epoch)return
      const extra=new Set()
      for(const [px,pz] of points){
        const x=Math.floor(px/512),z=Math.floor(pz/512)
        for(let i=x-3;i<=x+3;i++)for(let j=z-3;j<=z+3;j++){
          const row=catalog[i+','+j]
          if(row)extra.add(row)
        }
      }
      regions.push(extra)
    }
    const cellKey=points.map(p=>Math.floor(p[0]/256)+','+Math.floor(p[1]/256)).join('|')
    for(const rows of regions)for(const row of this.nearby38(rows,points,boot,cellKey)){
      const id=row[5],kind=row[0];if(kind==="ledges")continue
      if(boot===true&&kind==="physics")continue
      if(!this.population && (kind==="people"||kind==="routes"))continue
      if(boot&&["kerb","parks","people","routes"].includes(kind))continue
      const expand=boot==="horizon"&&["roads","walk","mesh","ground"].includes(kind)
      const radius=boot?Math.min(expand?700:160,radii[kind]):radii[kind]
      for(const [a,b,cost,exit] of points){
        if(row[1]>a+radius||row[3]<a-radius||row[2]>b+radius||row[4]<b-radius)continue
        const dist=distance(row,a,b)
        const score=dist+cost+(kind==='physics'?-160:['curb','facades','details'].includes(kind)?-115:['people','routes'].includes(kind)?-55:0)
        if(dist<=(exit?Math.min(radius,kind==="mesh"||kind==="ground"?700:220):radius) && score<(wanted.get(id)?.score??Infinity))wanted.set(id,{score,row})
      }
    }
    for(const [id,row] of this.resident){
      if(wanted.has(id))continue
      const radius=radii[row[0]]
      const keep=radius+Math.max(64,Math.min(144,Math.hypot(vx,vz)*1.2))
      if(points.every(([a,b,,exit])=>distance(row,a,b)>(exit?Math.min(radius,["mesh","ground"].includes(row[0])?700:220)+64:keep))){
        this.resident.delete(id)
        this.emit({type:'drop',id})
        release38(this,id)
      }
    }
    for(const [id,request] of this.active)if(!wanted.has(id))request.controller.abort()
    this.jobs=[...wanted.values()].filter(({row})=>!this.resident.has(row[5])).sort((a,b)=>a.score-b.score)
    this.pump()
  }
  blocked39(){return this.hidden39||this.unread38>=8388608}
  resume39(){
    if(this.blocked39())return
    const wake=this.wake38
    this.wake38=null
    this.pump()
    wake?.()
  }
  pump(){
    while(this.active.size<5&&this.jobs.length&&!this.blocked39()){
      if(this.busy39&&this.active.size&&this.jobs[0].score>480)return
      const pending39=this.jobs[0].row
      if(this.active.size&&this.reserved39+(this.unread38||0)+pending39[6]>8388608)return
      const {row}=this.jobs.shift(),id=row[5]
      if(this.resident.has(id))continue
      const current=this.active.get(id)
      if(current){
        if(current.controller.signal.aborted){this.jobs.push({row});if(this.jobs.every(({row:r})=>this.active.has(r[5])))return}
        continue
      }
      const controller=new AbortController()
      this.reserved39+=row[6]
      const job=this.get(id+'.bin',controller.signal).then(b=>{
        controller.signal.throwIfAborted()
        return packet(row,b)
      }).then(async data=>{
        controller.signal.throwIfAborted()
        await resolve34(this,row,data,controller.signal)
        if(controller.signal.aborted)return
        this.resident.set(id,row)
        this.emit({type:'load',row,data},[data.buffer])
      }).catch(e=>{
        if(!controller.signal.aborted)this.emit({type:'error',id,error:String(e)})
      }).finally(()=>{this.reserved39-=row[6];controller.abort();if(!this.resident.has(id))release38(this,id);this.active.delete(id);this.pump()})
      this.active.set(id,{controller,job})
    }
  }
  async drain(){
    while(this.active.size||this.jobs.length){
      if(this.active.size)await Promise.all([...this.active.values()].map(v=>v.job))
      else if(this.blocked39())await (this.wait38??=new Promise(done=>this.wake38=()=>{this.wait38=null;done()}))
      else this.pump()
    }
  }
}
// Project opaque crossing triangles once into 128m tiles. Keep the underside
// and top of the deck distinct from ground and the tower above.
export class DeckTiles {
  cells=new Map()
  add(data,parts){
    const buf=new DataView(data.buffer,data.byteOffset,data.byteLength)
    for(const [,n,start,h,w] of parts){
      if(h!==1||w!==1||data[start+n*60]<112)continue
      for(let i=0;i<n;i++){
        const off=start+i*36, f=k=>buf.getFloat32(off+4*k,true)
        const ax=f(0),az=f(2),bx=f(3),bz=f(5),cx=f(6),cz=f(8)
        const det=(bz-cz)*(ax-cx)+(cx-bx)*(az-cz)
        if(Math.abs(det)<.001)continue
        const ay=f(1),by=f(4),cy=f(7)
        for(let z=Math.ceil(Math.min(az,bz,cz));z<=Math.max(az,bz,cz);z++)
        for(let x=Math.ceil(Math.min(ax,bx,cx));x<=Math.max(ax,bx,cx);x++){
          const a=((bz-cz)*(x-cx)+(cx-bx)*(z-cz))/det
          const b=((cz-az)*(x-cx)+(ax-cx)*(z-cz))/det
          if(a<-.0001||b<-.0001||a+b>1.0001)continue
          const y=Math.round(ay*a+by*b+cy*(1-a-b))
          if(y<1||y>254)continue
          const key=(x>>7)*1024+(z>>7)
          let tile=this.cells.get(key)
          if(!tile)this.cells.set(key,tile=new Uint8Array(128*128*2))
          const k=((z&127)*128+(x&127))*2
          tile[k]=Math.min(tile[k]||255,y)
          tile[k+1]=Math.max(tile[k+1],y)
        }
      }
    }
  }
  region(ox,oz){
    let out=null
    for(let z=oz>>7;z<=(oz+511)>>7;z++)for(let x=ox>>7;x<=(ox+511)>>7;x++){
      const tile=this.cells.get(x*1024+z)
      if(!tile)continue
      out??=new Uint8Array(512*512*2)
      const dx=x*128-ox,dz=z*128-oz
      for(let j=Math.max(0,-dz);j<Math.min(128,512-dz);j++){
        const start=Math.max(0,-dx)
        out.set(tile.subarray((128*j+start)*2,(128*j+Math.min(128,512-dx))*2),((dz+j)*512+dx+start)*2)
      }
    }
    return out
  }
}

// Ray acceleration structure. Cull tiles before copying geometry into the
// moving 256 m window. Each 4 m cell references actual triangle records.
function descending40(a,b){return (b&1048575)-(a&1048575)}
export class TriangleGrid {
 tiles=new Map()
 add(id,row,raw){
  const kind=['mesh','roads','walk','kerb','parks'].indexOf(row[0])
  if(kind<0)return
  const count=raw.length/(kind===0?28:20)
  const src=new Float32Array(raw.buffer,raw.byteOffset,count*3)
  this.tiles.set(id,{row,kind,v:src.slice()})
 }
 crossing(id,raw,parts){
  const view=new DataView(raw.buffer,raw.byteOffset,raw.byteLength)
  const positions=new Float32Array(parts.reduce((s,r)=>s+9*r[1],0))
  let used=0
  for(const [,n,start,h,w] of parts){
   if(h===1&&w===1&&raw[start+n*60]<112)continue
   for(let i=0;i<n*9;i++)positions[used++]=view.getFloat32(start+4*i,true)
  }
  let x0=Infinity,z0=Infinity,x1=-Infinity,z1=-Infinity
  for(let i=0;i<used;i+=3){
   x0=Math.min(x0,positions[i]);x1=Math.max(x1,positions[i])
   z0=Math.min(z0,positions[i+2]);z1=Math.max(z1,positions[i+2])
  }
  this.tiles.set('deck'+id,{row:['deck',x0,z0,x1,z1],kind:5,v:positions.subarray(0,used)})
 }
 render(ox,oz){
  const tops39=this.tops39??=new Float32Array(4096)
  tops39.fill(-Infinity)
  const cells=this.cells39??=Array.from({length:4096},()=>[])
  for(const c of cells)c.length=0
  const out=this.spare39||new Float32Array(256*256*4)
  if(this.spare39){out.fill(0);this.spare39=null}
  let tail=65536, refs=0, omitted=0
  for(const {row,kind,v} of this.tiles.values()){
   if(row[1]>ox+256||row[2]>oz+256||row[3]<ox||row[4]<oz)continue
   for(let i=0;i<v.length;i+=9){
    const x=v[i]-ox,z=v[i+2]-oz,y=v[i+1]
    const bx=v[i+3]-ox,bz=v[i+5]-oz,by=v[i+4]
    const cx=v[i+6]-ox,cz=v[i+8]-oz,cy=v[i+7]
    const l=Math.max(0,Math.floor(Math.min(x,bx,cx)/4)),r=Math.min(63,Math.floor(Math.max(x,bx,cx)/4))
    const t=Math.max(0,Math.floor(Math.min(z,bz,cz)/4)),b=Math.min(63,Math.floor(Math.max(z,bz,cz)/4))
    if(l>r||t>b)continue
    const count=(r-l+1)*(b-t+1)
    if(tail-3<4096+Math.ceil((refs+count)/4)){omitted++;continue}
    // Inverse basis, precomputed once for all pixels. Row 0 is
    // the surface plane. Rows 1 and 2 return barycentric coordinates.
    const ex=bx-x,ey=by-y,ez=bz-z,fx=cx-x,fy=cy-y,fz=cz-z
    const nx=ey*fz-ez*fy,ny=ez*fx-ex*fz,nz=ex*fy-ey*fx
    const norm2=nx*nx+ny*ny+nz*nz
    if(norm2<1e-10)continue
    const inv=1/Math.sqrt(norm2)
    const ux=(fy*nz-fz*ny)/norm2,uy=(fz*nx-fx*nz)/norm2,uz=(fx*ny-fy*nx)/norm2
    const vx=(ny*ez-nz*ey)/norm2,vy=(nz*ex-nx*ez)/norm2,vz=(nx*ey-ny*ex)/norm2
    tail-=3
    out[tail*4+0]=nx*inv
    out[tail*4+1]=ny*inv
    out[tail*4+2]=nz*inv
    out[tail*4+3]=-(nx*x+ny*y+nz*z)*inv
    out[tail*4+4]=ux
    out[tail*4+5]=uy
    out[tail*4+6]=uz
    out[tail*4+7]=-(ux*x+uy*y+uz*z)
    out[tail*4+8]=vx
    out[tail*4+9]=vy
    out[tail*4+10]=vz
    out[tail*4+11]=-(vx*x+vy*y+vz*z)
    // Integers through 24 bits round trip exactly in a float32 texture.
    // Bits 20..23 mark occupied height bands. Expand at both ends to
    // cover plane/barycentric rounding in the fragment shader.
    const low=Math.min(y,by,cy)-.125,high=Math.max(y,by,cy)+.125
    const bands=(low<=2?1:0)|(low<=10&&high>=2?2:0)|(low<=32&&high>=10?4:0)|(high>=32?8:0)
    const ref=tail+65536*kind+(Math.max(y,by,cy)>1?524288:0)+bands*1048576
    // Project onto all three edge normals to reject cells outside a
    // triangle, including the line projections of vertical walls.
    const outside=(dx,dz,u,w,a,c)=>{
     const side=dx*w-dz*u,far=dx*c-dz*a,pad=2.01*(Math.abs(dx)+Math.abs(dz))
     return side<Math.min(0,far)-pad||side>Math.max(0,far)+pad
    }
    for(let j=t;j<=b;j++)for(let k=l;k<=r;k++){
     const X=k*4+2,Z=j*4+2
     if(outside(bx-x,bz-z,X-x,Z-z,cx-x,cz-z)||
        outside(cx-bx,cz-bz,X-bx,Z-bz,x-bx,z-bz)||
        outside(x-cx,z-cz,X-cx,Z-cz,bx-cx,bz-cz))continue
     const cell39=j*64+k
     tops39[cell39]=Math.max(tops39[cell39],y,by,cy)
     cells[cell39].push(ref)
     refs++
    }
   }
  }
  // Keep the first and exclusive last index for each low height band.
  // The existing ID ordering determines ties, so keep all intervening IDs.
  const starts=new Int32Array(3),ends=new Int32Array(3)
  let cursor=16384
  for(let i=0;i<cells.length;i++){
   const ids=cells[i]
   // Separate ground triangles so high rays skip street furniture.
   if(ids.length>1)ids.sort(descending40)
   let high=0
   while(high<ids.length&&(ids[high]&524288)!==0)high++
   out[i*4+3]=ids.length?tops39[i]:0
   out[i*4+2]=high
   out[i*4]=cursor
   out[i*4+1]=ids.length
   if(ids.length){
    out.set(ids,cursor)
    if(ids.length<64){
     starts.fill(63)
     ends.fill(0)
     for(let j=0;j<ids.length;j++){
      const mask=ids[j]>>>20
      for(let band=0;band<3;band++)if(mask&(1<<band)){
       if(starts[band]===63)starts[band]=j
       ends[band]=j+1
      }
     }
     // 24 exact bits per float. X = cursor:18 + first2:6.
     // Y = count:6 + first0:6 + end0:6 + end2:6.
     // Z = high count:6 + first1:6 + end1:6. Bit 23 means raw counts.
     out[i*4]+=starts[2]<<18
     out[i*4+1]+=(starts[0]<<6)|(ends[0]<<12)|(ends[2]<<18)
     out[i*4+2]+=(starts[1]<<6)|(ends[1]<<12)
    }else out[i*4+2]+=8388608
   }
   cursor+=ids.length
  }
  return {out,omitted,count:(65536-tail)/3,refs}
 }
}

// Bake four street-level horizon slopes when the roof field changes.
// At 4 m per texel the cache is 64 KiB. Lighting rotates in the shader,
// so changing the time of day never walks the city or rebuilds this map.
export function streetLightCache(height){
 const out=new Uint8Array(128*128*4)
 for(let y=2;y<510;y+=4)for(let x=2;x<510;x+=4){
   const i=y*512+x,j=((y>>2)*128+(x>>2))*4
   let east=0,west=0,south=0,north=0
   for(const d of lightOffsets){
     if(x+d<512)east=Math.max(east,height[i+d]/d)
     if(x>=d)west=Math.max(west,height[i-d]/d)
     if(y+d<512)south=Math.max(south,height[i+d*512]/d)
     if(y>=d)north=Math.max(north,height[i-d*512]/d)
   }
   out[j]=Math.min(255,64*east);out[j+1]=Math.min(255,64*west)
   out[j+2]=Math.min(255,64*south);out[j+3]=Math.min(255,64*north)
 }
 return out
}
const lightOffsets=[4,8,14,22,34,50,72,96]

import {RoofField} from './heights.mjs'
if(typeof self!=='undefined'&&typeof document==='undefined'){
  const triangles=new TriangleGrid(), field=new RoofField(), decks=new Map(), parts=[[[0, 8567, 0, 1, 1], [1, 66, 514021, 75, 250], [2, 24, 536731, 300, 500], [3, 12, 688171, 400, 200], [4, 16, 768891, 400, 200], [5, 12, 849851, 400, 200], [6, 172, 930571, 400, 200], [7, 208, 1020891, 169, 50], [8, 44, 1041821, 1000, 250], [9, 4, 1294461, 500, 100], [10, 96, 1344701, 200, 200]], [[0, 7386, 0, 1, 1], [1, 2, 443161, 387, 1020], [2, 55, 838021, 298, 428], [3, 49, 968865, 387, 1020], [4, 48, 1366545, 139, 762], [5, 408, 1475343, 224, 95], [6, 8, 1521103, 309, 270], [7, 12, 1605013, 97, 85], [8, 8, 1613978, 756, 164], [9, 8, 1738442, 104, 191], [10, 18, 1758786, 58, 53], [11, 32, 1762940, 159, 98], [12, 8, 1780442, 1027, 164], [13, 208, 1949350, 500, 4088], [14, 48, 4005830, 54, 69], [15, 284, 4012436, 1000, 1983]], [[0, 4928, 0, 1, 1], [1, 5, 295681, 200, 220], [2, 5, 339981, 200, 220], [3, 2, 384281, 200, 220], [4, 5, 428401, 200, 220], [5, 2, 472701, 80, 100], [6, 12, 480821, 200, 300], [7, 39, 541541, 200, 300], [8, 2, 603881, 80, 100], [9, 18, 612001, 100, 240], [10, 2, 637081, 200, 220], [11, 5, 681201, 200, 220], [12, 24, 725501, 205, 310], [13, 57, 790491, 80, 100], [14, 30, 801911, 120, 50], [15, 184, 809711, 93, 48], [16, 144, 825215, 16, 512], [17, 312, 842047, 16, 512], [18, 208, 868959, 16, 512], [19, 128, 889631, 64, 256], [20, 16, 913695, 512, 512], [21, 16, 1176799, 520, 280], [22, 64, 1323359, 100, 200], [23, 106, 1347199, 200, 220], [24, 32, 1397559, 150, 300], [25, 40, 1444479, 100, 100], [26, 554, 1456879, 200, 200]], [[0, 2484, 0, 1, 1], [1, 34, 149041, 180, 180], [2, 8, 183481, 500, 1363], [3, 32, 865461, 150, 73], [4, 64, 878331, 43, 351], [5, 64, 897264, 21, 28], [6, 32, 901692, 59, 245], [7, 5, 918067, 500, 3000], [8, 7, 2418367, 500, 3000], [9, 7, 3918787, 500, 3000], [10, 12, 5419207, 500, 1200], [11, 14, 6019927, 500, 3000], [12, 30, 7520767, 563, 1200], [13, 194, 8198167, 1200, 1200]], [[0, 2504, 0, 1, 1], [1, 152, 150241, 500, 4088]], [[0, 5690, 0, 1, 1], [1, 84, 341401, 93, 1024], [2, 56, 441673, 139, 256], [3, 64, 480617, 120, 50], [4, 16, 490457, 30, 200], [5, 194, 497417, 80, 164], [6, 680, 522177, 90, 184]], [[0, 1393, 0, 1, 1], [1, 2, 83581, 128, 512], [2, 3, 149237, 128, 512], [3, 2, 214953, 128, 512], [4, 3, 280609, 128, 512], [5, 3, 346325, 128, 512], [6, 2, 412041, 128, 512], [7, 3, 477697, 128, 512], [8, 2, 543413, 128, 512], [9, 3, 609069, 128, 512], [10, 3, 674785, 128, 512], [11, 4, 740501, 128, 512], [12, 3, 806277, 128, 512], [13, 2, 871993, 128, 512], [14, 3, 937649, 128, 512], [15, 4, 1003365, 128, 512], [16, 2, 1069141, 128, 512], [17, 3, 1134797, 128, 512], [18, 2, 1200513, 128, 512], [19, 3, 1266169, 128, 512], [20, 2, 1331885, 128, 512], [21, 3, 1397541, 23, 195], [22, 3, 1402206, 23, 195], [23, 3, 1406871, 23, 195], [24, 3, 1411536, 23, 195], [25, 3, 1416201, 128, 512], [26, 9, 1481917, 128, 512], [27, 2, 1547993, 128, 512], [28, 3, 1613649, 128, 512], [29, 68, 1679365, 100, 80], [30, 3, 1691445, 128, 512], [31, 2, 1757161, 128, 512], [32, 28, 1822817, 93, 21], [33, 3, 1826450, 23, 195], [34, 32, 1831115, 195, 210], [35, 80, 1873985, 142, 800], [36, 3, 1992385, 23, 195], [37, 3, 1997050, 23, 195], [38, 3, 2001715, 23, 195], [39, 1632, 2006380, 226, 195]]]
  // Refresh the field during traversal even when distant tile requests
  // outlive the current streaming epoch.
  let focus, pulse
  function publishField(){
    if(!focus)return
    const h=field.render(...focus)
    if(h){
      // Negative values encode clearance and deck top in otherwise empty cells.
      let deck=null
      for(const tiles of decks.values()){
        const layer=tiles.region(h.ox,h.oz)
        if(!layer)continue
        if(!deck){deck=layer;continue}
        for(let j=0;j<layer.length;j+=2)if(layer[j]){
          deck[j]=Math.min(deck[j]||255,layer[j])
          deck[j+1]=Math.max(deck[j+1],layer[j+1])
        }
      }
      // Compute the actual overpass ceiling in the same pass that packs the spans.
      h.deckCeiling=1
      if(deck)for(let i=0;i<h.data.length;i++){
        if(!h.data[i] && deck[2*i]){
          h.data[i]=-(256*deck[2*i]+deck[2*i+1])
          h.deckCeiling=Math.max(h.deckCeiling,deck[2*i+1]+1)
        }
      }
      h.ceiling=Math.max(h.ceiling,h.deckCeiling)
      const g=triangles.render(h.ox+128,h.oz+128)
      h.geometry=g.out
      h.omitted=g.omitted
      h.faces=g.count
      // The main thread checks mesh residency independently of this snapshot.
      const nearby=[]
      for(const [id,[r,,walls]] of field.tiles){
        if(distance(r,...focus)>210)continue
        for(let i=0;i<walls.length;i+=6){
          const dx=(walls[i]+walls[i+3])*.5-focus[0],dz=(walls[i+2]+walls[i+5])*.5-focus[1]
          const d=dx*dx+dz*dz
          if(d<210*210)nearby.push({d,id,walls,i})
        }
      }
      nearby.sort((a,b)=>a.d-b.d)
      const chosen=nearby.slice(0,128)
      h.wallOwners=JSON.stringify(chosen.map(w=>w.id))
      h.walls=new Float32Array(chosen.length*6)
      chosen.forEach(({walls,i},k)=>h.walls.set(walls.subarray(i,i+6),6*k))
      h.streetLight=streetLightCache(h.data)
      postMessage(h,[h.data.buffer,g.out.buffer,h.walls.buffer,h.streetLight.buffer])
    }
  }
  function scheduleField(){
    if(!pulse)pulse=setTimeout(()=>{pulse=null;publishField()},140)
  }
  const stream=new WindowStream(new URL('./data/',import.meta.url),(msg,transfer)=>{
    if(msg.type==='load')triangles.add(msg.row[5],msg.row,msg.data)
    if(msg.type==='drop'||msg.type==='load'){
      const row=msg.type==='drop'?triangles.tiles.get(msg.id)?.row:msg.row
      if(msg.type==='drop')triangles.tiles.delete(msg.id)
      if(row){
        const border=row[0]==='mesh'?0:128
        if(row[1]<=field.ox+512-border&&row[3]>=field.ox+border&&row[2]<=field.oz+512-border&&row[4]>=field.oz+border&&
          ['mesh','roads','walk','kerb','parks'].includes(row[0])){
          field.dirty=true
          scheduleField()
        }
      }
    }
    if(msg.type==='load'&&msg.row[0]==='boulevard')msg.sweep40=sweep40(msg.data,msg.row[9]||0)
    if(msg.type==='load'&&msg.row[0]==='mesh'){field.add(msg.row[5],msg.row,msg.data);if(field.dirty)scheduleField()}
    if(msg.type==='drop')field.tiles.delete(msg.id)
    if(msg.type==='load'&&msg.row[0]==='mesh'){
      const f=new Float32Array(msg.data.buffer,msg.data.byteOffset,msg.data.byteLength/4)
      const n=f.length/7, cells=new Map(), samples=[]
      // Match the flat wall selector. Roof and wall layers share one packed
      // word, but only one of them is sampled on each triangle.
      for(let i=0;i<n;i+=3){
        const x=Math.floor(f[3*i]/64), z=Math.floor(f[3*i+2]/64), v=f[5*n+2*i+1]|0
        const k=x*65536+z
        let bin=cells.get(k)
        if(!bin){bin=new Set();cells.set(k,bin)}
        let wall=(f[5*n+2*i]&3)===2
        if(wall){
          const j=3*i, ax=f[j+3]-f[j], ay=f[j+4]-f[j+1], az=f[j+5]-f[j+2]
          const bx=f[j+6]-f[j], by=f[j+7]-f[j+1], bz=f[j+8]-f[j+2]
          const nx=ay*bz-az*by, ny=az*bx-ax*bz, nz=ax*by-ay*bx
          wall=ny*ny<.82*.82*(nx*nx+ny*ny+nz*nz)
        }
        bin.add(wall?v&255:(v>>>8)&255)
      }
      for(const [key,bin] of cells){
        const x=Math.round(key/65536)
        samples.push(x,key-x*65536,bin.size,...bin)
      }
      msg.bins=new Int32Array(samples)
      const pieces=sectors33(msg.data)
      if(pieces){
        msg.data=pieces.data
        msg.sections=new Int32Array(pieces.meta)
        transfer=[msg.data.buffer,msg.sections.buffer]
      }
      const indexed=pieces?null:indexCity(msg.data)
      if(indexed){
        msg.row=[...msg.row,indexed.count]
        msg.data=indexed.data
        transfer=[msg.data.buffer]
      }
      transfer.push(msg.bins.buffer)
    }
    if(msg.type==='load'&&['roads','walk','kerb','parks'].includes(msg.row[0])){
      const indexed=indexStreet(msg.data)
      if(indexed){msg.streetVertices=indexed.count;msg.data=indexed.data;transfer=[msg.data.buffer]}
    }
    if(msg.type==='load'||msg.type==='shape34'){
      msg.credit38=transfer.reduce((n,b)=>n+b.byteLength,0)
      stream.unread38=(stream.unread38||0)+msg.credit38
    }
    postMessage(msg,transfer)
  })
  let sector='',paintJob38
  async function paint(x,z){
    const a=Math.floor(x/256)*8+1024,b=Math.floor(z/256)*8+1024
    const key=a+'_'+b
    if(sector===key)return
    sector=key
    paintJob38?.abort()
    const job=paintJob38=new AbortController()
    try{
      const r=await fetch('paving/lines_'+key+'.bin',{priority:'low',signal:job.signal})
      if(!r.ok){if(r.status!==404)throw Error(r.status);return}
      const data=new Uint8Array(await inflate(await r.arrayBuffer()))
      if(sector!==key)return
      const lanes=new Float32Array(data.buffer,data.byteOffset,data.byteLength/4)
      for(let cell=0;cell<lanes.length;cell+=100){
        for(let j=0;j<lanes[cell];j++){
          const k=cell+4+8*j
          const dx=lanes[k+2]-lanes[k],dz=lanes[k+3]-lanes[k+1]
          const len=Math.hypot(dx,dz)
          lanes[k+2]=len?dx/len:0
          lanes[k+3]=len?dz/len:0
          lanes[k+5]=len
        }
      }
      if(job.signal.aborted)return
      postMessage({type:'paint',data,x:(a-1030)*32,z:(b-1030)*32},[data.buffer])
    }catch(e){if(job.signal.aborted)return;if(sector===key)sector='';console.warn('Lane data unavailable',e)}
  }
  // Tracker requests never change the gameplay window, its residency or collision grid.
  const trackerRegions=new Map()
  let trackerJob
  async function trackerView({id,x,z,radius,known}){
    trackerJob?.abort()
    if(!radius){trackerRegions.clear();return}
    trackerJob=new AbortController()
    const {signal}=trackerJob, sent=new Set(known)
    function send(row,v){
      if(signal.aborted||sent.has(row[5]))return
      sent.add(row[5])
      // Keep the worker's original triangle array intact. Suppress the long
      // triangulation diagonal on rectangular facades.
      const copy=new Float32Array(v.length/3*4)
      for(let i=0,j=0;i<v.length;i+=9){
        let longest=-1,skip=0
        for(let k=0;k<3;k++){
          const a=i+(k+1)%3*3,b=i+(k+2)%3*3
          const d=(v[a]-v[b])**2+(v[a+1]-v[b+1])**2+(v[a+2]-v[b+2])**2
          if(d>longest){longest=d;skip=k}
        }
        for(let k=i;k<i+9;k+=3){
          copy[j++]=v[k];copy[j++]=v[k+1];copy[j++]=v[k+2];copy[j++]=skip
        }
      }
      postMessage({type:'tracker',id,tiles:[{key:row[5],bounds:row.slice(1,5),v:copy}]},[copy.buffer])
    }
    try{
      for(const {row,kind,v} of triangles.tiles.values())
        if(kind===0&&distance(row,x,z)<radius)send(row,v)
      const index=await stream.index, keys=new Set(), rows=new Map()
      for(let i=Math.floor((x-radius)/2048);i<=Math.floor((x+radius)/2048);i++)
        for(let j=Math.floor((z-radius)/2048);j<=Math.floor((z+radius)/2048);j++){
          const key=index[i+','+j]
          if(key)keys.add(key)
        }
      await Promise.all([...keys].map(async key=>{
        let list=trackerRegions.get(key)
        if(!list){
          const local=stream.regions.get(key)
          const region=local?await local.promise:JSON.parse(new TextDecoder().decode(await inflate(await stream.get(key+'.idx',signal))))
          signal.throwIfAborted()
          list=region.filter(r=>r[0]==='mesh')
          trackerRegions.set(key,list)
          if(trackerRegions.size>32)trackerRegions.delete(trackerRegions.keys().next().value)
        }
        for(const row of list)if(!sent.has(row[5])&&distance(row,x,z)<radius)rows.set(row[5],row)
      }))
      const queue=[...rows.values()].sort((a,b)=>distance(a,x,z)-distance(b,x,z))
      async function next(){
        while(queue.length&&!signal.aborted){
          const row=queue.shift(),key=row[5]
          const data=triangles.tiles.get(key)?.v
          if(data){send(row,data);continue}
          const raw=await packet(row,await stream.get(key+'.bin',signal))
          send(row,new Float32Array(raw.buffer,raw.byteOffset,raw.length/28*3))
        }
      }
      await Promise.all([next(),next(),next()])
      if(!signal.aborted)postMessage({type:'tracker',id,done:true})
    }catch(e){
      if(!signal.aborted)postMessage({type:'tracker',id,error:String(e)})
    }
  }
  self.onmessage=async({data})=>{
    if(data.tracker)return trackerView(data)
    if(data.credit38){
      stream.unread38=Math.max(0,stream.unread38-data.credit38)
      stream.resume39()
      return
    }
    if(data.hidden39!==undefined||data.busy39!==undefined){
      if(data.hidden39!==undefined)stream.hidden39=data.hidden39
      if(data.busy39!==undefined)stream.busy39=data.busy39
      stream.resume39()
      return
    }
    if(data.release39!==undefined){
      decks.delete(data.release39)
      triangles.tiles.delete('deck'+data.release39)
      field.dirty=true;scheduleField()
      return
    }
    if(data.crossing){
      try{triangles.crossing(data.id,data.crossing,parts[data.id]);const tile=new DeckTiles();tile.add(data.crossing,parts[data.id]);decks.set(data.id,tile);field.dirty=true;scheduleField()}
      finally{postMessage({type:'crossing',id:data.id,generation:data.generation,ok:true,data:data.crossing},[data.crossing.buffer])}
      return
    }
    if(data.recycle){field.free=data.recycle;if(data.geometry)triangles.spare39=data.geometry;return}
    stream.population=!!data.population
    focus=data.args
    scheduleField()
    paint(...data.args)
    try{
      const task=stream.move(...data.args),epoch=stream.epoch
      await task
      if(epoch!==stream.epoch)return
      await stream.drain()
      if(epoch===stream.epoch){
        publishField()
      }
      if(epoch===stream.epoch)postMessage({type:'idle',seq:data.seq,bytes:stream.bytes,count:stream.resident.size})
    }catch(e){postMessage({type:'error',error:String(e)})}
  }
}

// Preserve all seven source attribute bits per vertex, including material seams.
// Run after the height-field sampler has consumed the original triangles.
// Keep exact float bits at material seams and retain original winding.
let hash40=new Uint32Array(0), ids40=new Uint32Array(0)
function scratch40(n,hash){
 if(n>262144)return new Uint32Array(n)
 if(hash){
  if(hash40.length<n)hash40=new Uint32Array(n)
  else hash40.fill(0,0,n)
  return hash40.subarray(0,n)
 }
 if(ids40.length<n)ids40=new Uint32Array(2**Math.ceil(Math.log2(n)))
 return ids40.subarray(0,n)
}
export function indexStreet(raw){
 const src=new Uint32Array(raw.buffer,raw.byteOffset,raw.byteLength/4),n=src.length/5
 if(!Number.isInteger(n)||n<48)return null
 const seen=scratch40(1<<Math.ceil(Math.log2(n*2)),true),mask=seen.length-1
 const idx=scratch40(n,false)
 let count=0
 for(let i=0;i<n;i++){
   const a=i*3,b=n*3+i*2
   const x=src[a],y=src[a+1],z=src[a+2],u=src[b],v=src[b+1]
   let h=Math.imul(x,31)^Math.imul(y,191)^Math.imul(z,71)^u^v
   h=Math.imul(h^(h>>>16),0x45d9f3b)
   let j=(h^(h>>>16))&mask
   while(seen[j]){
     const r=seen[j]-1,t=n*3+r*2
     if(x===src[3*r]&&y===src[3*r+1]&&z===src[3*r+2]&&u===src[t]&&v===src[t+1])break
     j=(j+1)&mask
   }
   if(seen[j])idx[i]=seen[j]-1
   else{
     const p=count*3,q=n*3+count*2
     src[p]=x;src[p+1]=y;src[p+2]=z;src[q]=u;src[q+1]=v
     idx[i]=count;seen[j]=++count
   }
 }
 // In-place compaction requires restoring the original on a low-reuse mesh.
 if(count*5+n>=n*5){
   for(let i=n-1;i>=0;i--){
     const a=idx[i]*3,b=n*3+idx[i]*2
     src[3*i]=src[a];src[3*i+1]=src[a+1];src[3*i+2]=src[a+2]
     src[n*3+i*2]=src[b];src[n*3+i*2+1]=src[b+1]
   }
   return null
 }
 src.copyWithin(count*3,3*n,3*n+2*count)
 src.set(idx,5*count)
 return {data:raw.subarray(0,(count*5+n)*4),count}
}

export function indexCity(raw, output){
 const src=new Uint32Array(raw.buffer,raw.byteOffset,raw.byteLength/4)
 const n=src.length/7
 if(!Number.isInteger(n)||n<48)return null
 const dst=output??new Uint32Array(n*7),indices=scratch40(n,false)
 const table=scratch40(1<<Math.ceil(Math.log2(n*2)),true),mask=table.length-1
 let count=0
 for(let i=0;i<n;i++){
   const a=3*i,b=3*n+2*i,c=b+2*n
   const x=src[a],y=src[a+1],z=src[a+2],u=src[b],v=src[b+1],k=src[c],m=src[c+1]
   let h=Math.imul(x,31)^Math.imul(y,191)^Math.imul(z,71)^u^v^k^m
   h=Math.imul(h^(h>>>16),0x45d9f3b)
   let j=(h^(h>>>16))&mask
   while(table[j]){
     const r=table[j]-1
     if(x===src[3*r]&&y===src[3*r+1]&&z===src[3*r+2]&&u===src[3*n+2*r]&&v===src[3*n+2*r+1]&&k===src[5*n+2*r]&&m===src[5*n+2*r+1])break
     j=(j+1)&mask
   }
   if(table[j])indices[i]=indices[table[j]-1]
   else{
     table[j]=i+1;indices[i]=count
     const p=count*3,q=3*n+2*count,t=q+2*n
     dst[p]=x;dst[p+1]=y;dst[p+2]=z;dst[q]=u;dst[q+1]=v;dst[t]=k;dst[t+1]=m;count++
   }
 }
 if(7*count+n>=7*n)return null
 dst.copyWithin(3*count,3*n,3*n+2*count)
 dst.copyWithin(5*count,5*n,5*n+2*count)
 dst.set(indices,7*count)
 return {data:new Uint8Array(dst.buffer,dst.byteOffset,(7*count+n)*4),count}
}

// Split dense tiles before upload. Never split a triangle, quantize positions,
// or change winding. Physics and reflection fields consume the original tile.
// Reuse one bounded input buffer across sectors. Output is transferred to
// Godot, so write indexed data into its final position, never into scratch.
let sectorScratch = new Uint32Array(0)
export function sectors33(raw){
 const n=raw.byteLength/28
 if(n<12000||n%3)return null
 const f=new Float32Array(raw.buffer,raw.byteOffset,n*7)
 const groups=new Map()
 for(let i=0;i<n;i+=3){
  let k=Math.floor(f[3*i]/128)*65536+Math.floor(f[3*i+2]/128)
  if(!groups.has(k))groups.set(k,[])
  groups.get(k).push(i)
 }
 if(groups.size<2)return null
 const src=new Uint32Array(f.buffer,f.byteOffset,f.length)
 const data=new Uint32Array(src.length),meta=[]
 let offset=0,total=0
 for(const indices of groups.values()){
  const m=indices.length*3
  const words=m*7
  if(words<=262144 && sectorScratch.length<words)
    sectorScratch=new Uint32Array(2**Math.ceil(Math.log2(words)))
  const dst=words<=sectorScratch.length?sectorScratch.subarray(0,words):new Uint32Array(words)
  let j=0
  for(const i of indices){
   for(let a=0;a<9;a++)dst[3*j+a]=src[3*i+a]
   for(let a=0;a<6;a++){
    dst[3*m+2*j+a]=src[3*n+2*i+a]
    dst[5*m+2*j+a]=src[5*n+2*i+a]
   }
   j+=3
  }
  const indexed=indexCity(new Uint8Array(dst.buffer,0,dst.byteLength),data.subarray(offset,offset+words))
  const used=indexed?indexed.data.byteLength/4:words
  if(!indexed)data.set(dst,offset)
  meta.push(indexed?indexed.count:m,used)
  offset+=used;total+=m
 }
 if(total!==n)throw Error('Invalid city partition')
 return {data:new Uint8Array(data.buffer,0,offset*4),meta}
}

export function sweep40(raw,stalls){
 const bytes=raw.byteLength-24*stalls-4
 if(bytes<0||bytes%64)throw Error('Invalid boulevard packet')
 const v=new Float32Array(raw.buffer,raw.byteOffset+4,bytes/4)
 const cut=new DataView(raw.buffer,raw.byteOffset,4).getUint32(0,true)*16
 if(cut>v.length)throw Error('Invalid traffic count')
 const bounds=[]
 // Group complete instance records by travel midpoint. Keep the two
 // populations separate and leave the trailing parking records untouched.
 const bits=new Uint32Array(v.buffer,v.byteOffset,v.length)
 function split(k,start,end,depth){
   if(start===end)return
   let x=Infinity,y=Infinity,z=Infinity,X=-Infinity,Y=-Infinity,Z=-Infinity
   for(let i=start;i<end;i+=16){
     const a=v[i+3],b=v[i+7],c=v[i+11],s=v[i+12]
     const u=a-s*v[i+2],w=c-s*v[i+10]
     x=Math.min(x,a,u);X=Math.max(X,a,u)
     y=Math.min(y,b);Y=Math.max(Y,b)
     z=Math.min(z,c,w);Z=Math.max(Z,c,w)
   }
   if(depth<2 && end-start>=16*128 && Math.max(X-x,Z-z)>180){
     const axis=X-x>Z-z?3:11
     const mid=axis===3?(X+x)/2:(Z+z)/2
     let next=start
     for(let i=start;i<end;i+=16){
       if(v[i+axis]-.5*v[i+12]*v[i+axis-1]>=mid)continue
       if(next!==i)for(let j=0;j<16;j++){
         const t=bits[next+j];bits[next+j]=bits[i+j];bits[i+j]=t
       }
       next+=16
     }
     if(next-start>=16*24 && end-next>=16*24){
       split(k,start,next,depth+1)
       split(k,next,end,depth+1)
       return
     }
   }
   bounds.push(k,(end-start)/16,x-6,y-2,z-6,X-x+12,Y-y+6,Z-z+12)
 }
 split(0,0,cut,0)
 split(1,cut,v.length,0)
 return bounds
}
