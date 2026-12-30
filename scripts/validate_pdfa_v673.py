"""Optional independent validation of a REAL exported PDF. Requires veraPDF CLI."""
import argparse, shutil, subprocess, xml.etree.ElementTree as ET, os
p=argparse.ArgumentParser()
p.add_argument('profile',choices=['1a','1b','2a','2b','2u','3a','3b','3u','4','4e','4f'])
p.add_argument('pdf')
a=p.parse_args()
tool=os.environ.get('VERAPDF_CLI') or shutil.which('verapdf')
if not tool:p.error('veraPDF CLI is not installed. No compliance determination was made.')
r=subprocess.run([tool,'--format','xml','--flavour',a.profile,a.pdf],capture_output=True,check=False)
try:root=ET.fromstring(r.stdout)
except ET.ParseError:raise SystemExit('No valid XML report; validation could not be established.')
reports=[x for x in root.iter() if x.tag.rsplit('}',1)[-1]=='validationReport']
if r.returncode==0 and reports and all(x.attrib.get('isCompliant')=='true' for x in reports):
 print('veraPDF reports compliance:',a.profile)
else:
 print(r.stdout.decode(errors='replace'))
 raise SystemExit('PDF/A compliance not established.')
