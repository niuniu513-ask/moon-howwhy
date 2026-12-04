// File-based adapter; the MoonBit program performs all domain calculations.
import {readFileSync} from 'node:fs';
import {spawnSync} from 'node:child_process';
import {fileURLToPath} from 'node:url';
const root = fileURLToPath(new URL('../', import.meta.url));
const input = readFileSync(process.argv[2] ?? 0, 'utf8');
const requests = JSON.parse(input);
if (!Array.isArray(requests)) throw new Error('input must be a JSON array');
const merged=[];
// Avoid the Windows process argument-size limit.
for(let i=0;i<requests.length;i+=8){
 const data=JSON.stringify(requests.slice(i,i+8));
 if(data.length>24000) throw new Error('request chunk too large; reduce batch size');
 const r=spawnSync(process.execPath,[root+'_build/js/debug/build/cmd/batch/batch.js',data],{encoding:'utf8'});
 if(r.status!==0) throw new Error(r.stderr || 'build first with moon build --target js');
 const value=JSON.parse(r.stdout);
 if(!value.ok) {process.stdout.write(JSON.stringify(value)+'\n');process.exit(1);}
 merged.push(...value.result);
}
process.stdout.write(JSON.stringify({ok:true,result:merged},null,2)+'\n');
