import json, sys, collections
sys.path.insert(0, 'tool/geo')
S = 'tool/geo/'
g = json.load(open(S + 'graph.json'))
hexE = [tuple(e) for e in g['hex']]; linkE = [tuple(e) for e in g['link']]
rg = json.load(open('data/regions.json', encoding='utf-8'))
cluster = {r['id']: r['continent'] for r in rg['regions']}
tags = {r['id']: r['tags'] for r in rg['regions']}
P0 = dict(veldra='usa', oskary='canada', brenmoor='centam', talow='carib', hesmark='mexico', corvane='greenland',
  ardasca='uk', lumenne='ger', perrow='weur0', dunvar='eeur', sarnol='russia', ithmar='scand',
  kessol='turkey', marrabel='china', oyonde='casia', tivara='mongolia', qasserin='japan', elune='korea',
  nerrick='colven', falreach='andean', grestad='argur', solwyn='chile', umbrad='wafr', haldis='brazil',
  zorane='gulf', mitlan='egypt', baskoy='eastmed', rhoden='saudi', alvessa='safr', tunrick='eafr',
  yelvane='sasia', dorsan='iran', kresmir='thmy', pollarn='vnkl', wendrel='nafr', soriq='cafr',
  lirren='phil', amavi='indo', tessane='malsg', orlocay='nz', nurmak='aus', isbrae='pacific')
AR = dict(usa='أمريكا', canada='كندا', centam='أمريكا الوسطى', carib='الكاريبي', mexico='المكسيك', greenland='غرينلاند والقطب الشمالي',
 uk='المملكة المتحدة وأيرلندا', ger='ألمانيا', weur0='غرب وجنوب أوروبا', eeur='شرق أوروبا', russia='روسيا', scand='الدول الاسكندنافية',
 turkey='تركيا', china='الصين', casia='آسيا الوسطى', mongolia='منغوليا', japan='اليابان', korea='شبه الجزيرة الكورية',
 colven='كولومبيا وفنزويلا', andean='بيرو وبوليفيا والإكوادور', argur='الأرجنتين وأوروغواي', chile='تشيلي', wafr='غرب أفريقيا والساحل', brazil='البرازيل',
 gulf='دول الخليج', egypt='مصر', eastmed='شرق المتوسط', saudi='السعودية', safr='جنوب أفريقيا', eafr='شرق أفريقيا',
 sasia='جنوب آسيا', iran='إيران', thmy='تايلاند وميانمار', vnkl='فيتنام وكمبوديا ولاوس', nafr='شمال أفريقيا', cafr='وسط أفريقيا',
 phil='الفلبين', indo='إندونيسيا', malsg='ماليزيا وسنغافورة', nz='نيوزيلندا', aus='أستراليا', pacific='جزر المحيط الهادئ')
EN = dict(usa='United States', canada='Canada', centam='Central America', carib='Caribbean', mexico='Mexico', greenland='Greenland & Arctic',
 uk='UK & Ireland', ger='Germany', weur0='Western & Southern Europe', eeur='Eastern Europe', russia='Russia', scand='Scandinavia',
 turkey='Turkey', china='China', casia='Central Asia', mongolia='Mongolia', japan='Japan', korea='Korean Peninsula',
 colven='Colombia & Venezuela', andean='Andean States', argur='Argentina & Uruguay', chile='Chile', wafr='West Africa & Sahel', brazil='Brazil',
 gulf='Gulf States', egypt='Egypt', eastmed='Eastern Mediterranean', saudi='Saudi Arabia', safr='South Africa', eafr='East Africa',
 sasia='South Asia', iran='Iran', thmy='Thailand & Myanmar', vnkl='Vietnam, Cambodia & Laos', nafr='North Africa', cafr='Central Africa',
 phil='Philippines', indo='Indonesia', malsg='Malaysia & Singapore', nz='New Zealand', aus='Australia', pacific='Pacific Islands')
