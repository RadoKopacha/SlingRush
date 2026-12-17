import fs from 'node:fs';
import { NtExecutable, NtExecutableResource, Resource, Data } from 'resedit';
const icon = Data.IconFile.from(fs.readFileSync(process.argv[2]));
for (const path of process.argv.slice(3)) {
  const exe = NtExecutable.from(fs.readFileSync(path));
  const resources = NtExecutableResource.from(exe);
  const groups = Resource.IconGroupEntry.fromEntries(resources.entries);
  if (!groups.length) groups.push({id: 1, lang: 1033});
  for (const {id, lang} of groups) {
    Resource.IconGroupEntry.replaceIconsForResource(resources.entries, id, lang, icon.icons.map(i => i.data));
  }
  resources.outputResource(exe);
  fs.writeFileSync(path, Buffer.from(exe.generate()));
}
