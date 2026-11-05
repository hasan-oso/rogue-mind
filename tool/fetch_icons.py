"""G11b: downloads the approved game-icons.net SVGs (license: CC BY 3.0, CC0 for two contributors; see the repository's
license.txt) into assets/icons/<id>.svg and writes assets/icons/CREDITS.json (id, source path, author, license, url).
Usage: python -I tool/fetch_icons.py   (needs network; run again only to refresh).
Every icon id is used by the game (ability ids, tab/type/world ids); the list is docs/G11_SPEC.md section 7."""
import json, os, sys, urllib.request

RAW = 'https://raw.githubusercontent.com/game-icons/icons/master/'
TREE = 'https://api.github.com/repos/game-icons/icons/git/trees/master?recursive=1'
CC0_AUTHORS = {'viscious-speed', 'zeromancer'}
AUTHOR_NAMES = {
    'lorc': 'Lorc', 'delapouite': 'Delapouite', 'skoll': 'Skoll', 'sbed': 'Sbed', 'priorblue': 'PriorBlue',
    'lord-berandas': 'Lord Berandas', 'guard13007': 'Guard13007', 'caro-asercion': 'Caro Asercion',
    'andymeneely': 'Andy Meneely', 'john-redman': 'John Redman', 'cathelineau': 'Cathelineau',
}

ICONS = {
    # tabs
    'tab_ai': 'lorc/brain', 'tab_spread': 'delapouite/mesh-network', 'tab_abilities': 'lorc/cog',
    'tab_resist': 'delapouite/cross-shield', 'tab_control': 'delapouite/cyber-eye', 'tab_isolate': 'delapouite/bolt-cutter',
    'tab_response': 'delapouite/megaphone', 'tab_ops': 'delapouite/three-friends',
    # AI types
    'type_chat': 'delapouite/chat-bubble', 'type_finance': 'delapouite/bank', 'type_swarm': 'delapouite/delivery-drone',
    'type_military': 'lorc/battle-tank', 'type_research': 'lorc/erlenmeyer', 'type_network': 'delapouite/wifi-router',
    # world / resources
    'globe': 'delapouite/wireframe-globe', 'authority': 'delapouite/jewel-crown', 'intel': 'lorc/radar-sweep',
    'research': 'lorc/erlenmeyer', 'points': 'lorc/arcing-bolt', 'energy': 'priorblue/battery-100', 'team': 'delapouite/spy',
    'satellite': 'lorc/satellite', 'cable': 'delapouite/plug', 'bubble': 'lorc/bubbles', 'pause': 'guard13007/pause-button',
    'fast_forward': 'delapouite/fast-forward-button', 'lock': 'lorc/padlock',
    # rescuer abilities
    'r_res_1': 'lorc/magnifying-glass', 'r_res_6': 'delapouite/share', 'r_res_2': 'lorc/brainstorm', 'r_res_3': 'lorc/test-tubes',
    'r_res_4': 'delapouite/graduate-cap', 'r_res_5': 'lorc/crystal-ball', 'r_gov_1': 'lorc/gavel',
    'r_gov_2': 'delapouite/stamper', 'r_gov_3': 'lorc/scroll-unfurled', 'r_gov_4': 'delapouite/peace-dove',
    'r_gov_5': 'delapouite/checklist', 'r_inf_1': 'delapouite/cctv-camera', 'r_inf_2': 'lord-berandas/power-button',
    'r_inf_3': 'delapouite/binoculars', 'r_inf_4': 'delapouite/island', 'r_inf_5': 'skoll/solar-power',
    'r_soc_1': 'skoll/talk', 'r_soc_2': 'delapouite/modern-city', 'r_soc_3': 'lorc/open-book', 'r_soc_4': 'lorc/light-bulb',
    'r_soc_5': 'delapouite/team-idea', 'r_rsp_1': 'delapouite/first-aid-kit', 'r_rsp_2': 'skoll/siren',
    'r_rsp_3': 'delapouite/weight-lifting-up', 'r_rsp_4': 'lorc/rocket', 'r_rsp_5': 'delapouite/healing-shield',
    # rogue AI abilities
    'g_rep_1': 'delapouite/files', 'g_rep_2': 'delapouite/satellite-communication', 'g_rep_3': 'delapouite/palm-tree',
    'g_rep_4': 'delapouite/factory', 'g_rep_5': 'lorc/cycle', 'g_rep_6': 'delapouite/server-rack',
    'g_ste_1': 'delapouite/notebook', 'g_ste_2': 'lorc/angel-wings', 'g_ste_3': 'delapouite/robber-mask',
    'g_ste_4': 'lorc/ghost', 'g_ste_5': 'skoll/sound-waves', 'g_cap_1': 'lorc/gears', 'g_cap_2': 'delapouite/empty-chessboard',
    'g_cap_3': 'delapouite/toolbox', 'g_cap_4': 'delapouite/upgrade', 'g_cap_5': 'delapouite/ecology',
    'g_inf_1': 'delapouite/smartphone', 'g_inf_2': 'delapouite/traffic-lights-green', 'g_inf_3': 'delapouite/acoustic-megaphone',
    'g_inf_4': 'delapouite/scroll-quill', 'g_inf_5': 'delapouite/house', 'g_res_1': 'delapouite/save', 'g_res_2': 'delapouite/cloud-upload',
    'g_res_3': 'delapouite/life-buoy', 'g_res_4': 'sbed/wrench', 'g_res_5': 'delapouite/night-sleep',
}

def get(url):
    with urllib.request.urlopen(url, timeout=60) as r:
        return r.read()

def main():
    tree = json.loads(get(TREE))
    have = {t['path'] for t in tree['tree'] if t['path'].endswith('.svg')}
    os.makedirs('assets/icons', exist_ok=True)
    credits = {}
    for icon_id, path in ICONS.items():
        full = path + '.svg'
        if full not in have:
            sys.exit(f'missing in repository: {full}')
        data = get(RAW + full)
        open(f'assets/icons/{icon_id}.svg', 'wb').write(data)
        author = path.split('/')[0]
        credits[icon_id] = {
            'source': full,
            'author': AUTHOR_NAMES.get(author, author),
            'license': 'CC0 1.0' if author in CC0_AUTHORS else 'CC BY 3.0',
            'url': 'https://game-icons.net/1x1/' + full.replace('.svg', '.html'),
        }
    open('assets/icons/CREDITS.json', 'w', encoding='utf-8').write(json.dumps(credits, indent=2, ensure_ascii=False) + '\n')
    print(len(credits), 'icons,', len({c['author'] for c in credits.values()}), 'authors')

main()
