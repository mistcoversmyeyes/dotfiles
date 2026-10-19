import { gzipSync } from 'node:zlib';
export function archive(entries = [{name:'kconfig-lsp', text:'sample executable'}]) {
  const chunks = [];
  for (const {name, text='', type='0', link=''} of entries) {
    const b = Buffer.alloc(512); b.write(name,0,100); b.write('0000755\0',100); b.write('0000000\0',108); b.write('0000000\0',116);
    b.write(Buffer.byteLength(text).toString(8).padStart(11,'0')+'\0',124); b.write('00000000000\0',136); b.fill(32,148,156); b.write(type,156); b.write(link,157,100); b.write('ustar\0',257); b.write('00',263);
    const sum = b.reduce((a,v)=>a+v,0);b.write(sum.toString(8).padStart(6,'0')+'\0 ',148);
    chunks.push(b,Buffer.from(text),Buffer.alloc((512-Buffer.byteLength(text)%512)%512));
  }
  return gzipSync(Buffer.concat([...chunks,Buffer.alloc(1024)]));
}
