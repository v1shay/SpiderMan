import {createServer} from 'node:http'
import {createReadStream} from 'node:fs'
import {stat} from 'node:fs/promises'
const base=new URL('../dist/',import.meta.url)
const types={wasm:'application/wasm',html:'text/html; charset=utf-8',js:'text/javascript',mjs:'text/javascript',png:'image/png',webp:'image/webp',jpg:'image/jpeg',mp4:'video/mp4'}
createServer(async(req,res)=>{
 try{
  if(!['GET','HEAD'].includes(req.method))throw Error()
  const path=new URL(req.url,'http://localhost').pathname.slice(1)||'index.html'
  if(!/^[\w./-]+$/.test(path)||path.includes('..'))throw Error()
  let url=new URL(path,base)
  if(path==='index.html'||path==='index.wasm'){
   res.setHeader('Vary','Accept-Encoding')
   const encoded=new URL('index.wasm.br',base)
   const accepts=(req.headers['accept-encoding']||'').split(',').some(token=>token.trim()==='br')
   if(accepts && (await stat(encoded).catch(()=>null))?.isFile()){
    if(path==='index.html')res.setHeader('Server-Timing','wasmBr')
    else{
     url=encoded
     res.setHeader('Content-Encoding','br')
    }
   }
  }
  if(!url.href.startsWith(base.href))throw Error()
  const info=await stat(url)
  if(!info.isFile())throw Error()
  const type=path.split('.').at(-1)
  res.setHeader('Content-Type',types[type]||'application/octet-stream')
  res.setHeader('Cache-Control','no-store')
  const size=info.size
  let start=0,end=size-1
  if(type==='mp4'){
   res.setHeader('Accept-Ranges','bytes')
   const range=/^bytes=(\d*)-(\d*)$/.exec(req.headers.range||'')
   if(range){
    start=range[1]?Number(range[1]):Math.max(0,size-Number(range[2]))
    if(range[1]&&range[2])end=Math.min(end,Number(range[2]))
    if(start>end){res.writeHead(416,{'Content-Range':'bytes */'+size});res.end();return}
    res.statusCode=206;res.setHeader('Content-Range','bytes '+start+'-'+end+'/'+size)
   }
  }
  res.setHeader('Content-Length',end-start+1)
  if(req.method==='HEAD'||!size)return res.end()
  const stream=createReadStream(url,{start,end})
  res.on('close',()=>stream.destroy())
  stream.on('error',()=>res.destroy()).pipe(res)
 }catch{res.writeHead(404);res.end()}
}).listen(8898,'127.0.0.1',()=>console.log('http://127.0.0.1:8898'))
