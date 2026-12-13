// Checks that a locale file matches the English reference: same keys, same value types,
// same {0}/{1} placeholders, plural objects with an "other" form and {n}, and valid regexes.
// Usage: node scripts/check-locales.cjs <lang>   (or with no argument: check every locale)
const fs=require('fs'),path=require('path'),vm=require('vm');
// in a browser `window` is the global object, so window.I18N and bare I18N are the same thing
const DIR=path.join(__dirname,'..','src','locales');
const load=f=>{const ctx={};ctx.window=ctx;vm.createContext(ctx);vm.runInContext(fs.readFileSync(path.join(DIR,f),'utf8'),ctx);return ctx.I18N};
const arg=process.argv[2];
if(!arg){ // check all locales, exit non-zero if any fails
  const langs=fs.readdirSync(DIR).filter(f=>f.endsWith('.js')&&f!=='en.js').map(f=>f.slice(0,-3));
  const cp=require('child_process');let bad=0;
  for(const l of langs){const r=cp.spawnSync(process.execPath,[__filename,l],{encoding:'utf8'});process.stdout.write(r.stdout);if(r.status)bad++}
  process.exit(bad?1:0);
}
const lang=arg;
const en=load('en.js').en,all=load(lang+'.js'),L=all&&all[lang];
if(!L){console.log('FAIL: src/locales/'+lang+'.js must set I18N.'+lang);process.exit(1)}
const errs=[],ph=s=>(String(s).match(/\{\d\}/g)||[]).sort().join(',');
for(const k in en){
  if(!(k in L)){errs.push('missing key: '+k);continue}
  const a=en[k],b=L[k];
  if(Array.isArray(a)){if(!Array.isArray(b)||!b.length)errs.push('must be a non-empty array: '+k);continue}
  if(typeof a==='object'){if(typeof b!=='object'||Array.isArray(b)){errs.push('must be an object: '+k);continue}
    if(k==='kw'||k==='ask.kw'){for(const c in a)if(!Array.isArray(b[c]))errs.push(k+'.'+c+' must be an array');continue}   // keyword lists, not plurals
    if(!('other' in b))errs.push('plural without "other": '+k);
    for(const c in b){if(!['zero','one','two','few','many','other'].includes(c))errs.push('bad plural category '+c+' in '+k);if(!String(b[c]).includes('{n}')&&!['one','two'].includes(c))errs.push('plural form without {n}: '+k+'.'+c)}
    continue}
  if(typeof b!=='string'){errs.push('must be a string: '+k);continue}
  if(ph(a)!==ph(b))errs.push('placeholders differ in '+k+': en has '+ph(a)+' / '+lang+' has '+ph(b));
}
for(const k in L)if(!(k in en))errs.push('extra key not in en: '+k);
for(const k of ['amt.k','amt.m','kw.inc'])try{new RegExp(L[k],'iu')}catch(e){errs.push('invalid regex in '+k)}
if(!['ltr','rtl'].includes(L.dir))errs.push('dir must be ltr or rtl');
console.log(errs.length?'FAIL ('+errs.length+')\n'+errs.slice(0,40).join('\n'):'OK: '+lang+' matches en ('+Object.keys(en).length+' keys)');
process.exit(errs.length?1:0);
