// World-space local roof envelope, built in the streaming worker.
// Retain only the triangles that contribute to the horizontal projection.
export class RoofField {
  tiles=new Map()
  add(id,row,bytes){
    const v=new Float32Array(bytes.buffer,bytes.byteOffset,bytes.length/28*3)
    // Compact in a private scratch array. The source transfers intact to Godot.
    if(!this.scratch || this.scratch.length<v.length)this.scratch=new Float32Array(v.length)
    let n=0
    for(let i=0;i<v.length;i+=9){
      const det=(v[i+5]-v[i+8])*(v[i]-v[i+6])+(v[i+6]-v[i+3])*(v[i+2]-v[i+8])
      if(Math.abs(det)<.01 || Math.max(v[i+1],v[i+4],v[i+7])<=0)continue
      for(let j=0;j<9;j++)this.scratch[n++]=v[i+j]
    }
    this.tiles.set(id,[row,this.scratch.slice(0,n),solidWalls(v)])
    if(row[1]<=this.ox+512 && row[2]<=this.oz+512 && row[3]>=this.ox && row[4]>=this.oz)this.dirty=true
  }
  render(x,z){
    const ox=Math.floor(x/96)*96-208,oz=Math.floor(z/96)*96-208
    if(ox===this.ox&&oz===this.oz&&!this.dirty)return null
    this.ox=ox;this.oz=oz;this.dirty=false
    const out=this.free || new Float32Array(512*512)
    if(this.free){this.free=null;out.fill(0)}
    let ceiling=0
    for(const [r,v] of this.tiles.values()){
      if(r[1]>ox+512||r[2]>oz+512||r[3]<ox||r[4]<oz)continue
      for(let i=0;i<v.length;i+=9){
        const ax=v[i]-ox,az=v[i+2]-oz,bx=v[i+3]-ox,bz=v[i+5]-oz,cx=v[i+6]-ox,cz=v[i+8]-oz
        const left=Math.max(0,Math.ceil(Math.min(ax,bx,cx))),right=Math.min(511,Math.floor(Math.max(ax,bx,cx)))
        const top=Math.max(0,Math.ceil(Math.min(az,bz,cz))),bot=Math.min(511,Math.floor(Math.max(az,bz,cz)))
        if(left>right||top>bot)continue
        const inv=1/((bz-cz)*(ax-cx)+(cx-bx)*(az-cz))
        const stepA=(bz-cz)*inv,stepB=(cz-az)*inv
        const d1=v[i+1]-v[i+7],d2=v[i+4]-v[i+7]
        for(let j=top;j<=bot;j++){
          let a=((bz-cz)*(left-cx)+(cx-bx)*(j-cz))*inv
          let b=((cz-az)*(left-cx)+(ax-cx)*(j-cz))*inv
          for(let k=left;k<=right;k++,a+=stepA,b+=stepB){
            if(a< -1e-8||b< -1e-8||a+b>1.00000001)continue
            const o=j*512+k,h=v[i+7]+a*d1+b*d2
            if(h>out[o]){out[o]=h;if(h>ceiling)ceiling=h}
          }
        }
      }
    }
    return {type:'height',ox,oz,data:out,ceiling:Math.ceil(ceiling)+1}
  }
}

// Accept only exact upright rectangular pairs from the opaque building mesh.
// A roof envelope alone would also block cars under bridges and overhangs.
export function solidWalls(v){
  const out=[]
  for(let i=0;i+17<v.length;i+=9){
    if(v[i+4]-v[i+1]<8 || v[i]!==v[i+3] || v[i+2]!==v[i+5] ||
       v[i+4]!==v[i+7] || v[i+1]!==v[i+16] ||
       v[i+6]!==v[i+15] || v[i+8]!==v[i+17])continue
    if(v[i]!==v[i+9] || v[i+1]!==v[i+10] || v[i+2]!==v[i+11] ||
       v[i+6]!==v[i+12] || v[i+7]!==v[i+13] || v[i+8]!==v[i+14])continue
    const dx=v[i+6]-v[i],dz=v[i+8]-v[i+2]
    if(dx*dx+dz*dz>=144)out.push(v[i],v[i+1],v[i+2],v[i+6],v[i+7],v[i+8])
    i+=9
  }
  return new Float32Array(out)
}
