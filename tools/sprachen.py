#!/usr/bin/env python3
"""Erzeugt den Sprachblock fuer ui/x4mp_menu.lua aus den Texten unten und setzt ihn zwischen die Marker
-- SPRACHEN-BEGIN / -- SPRACHEN-ENDE. Sprachen = die von X4 (Sprach-IDs wie im Spiel)."""
import re, sys

EN = 44
S = {
44: dict(  # English
 koop="Co-op", host_h="Host", host_btn="Host co-op game",
 already="This game is already hosting (save %s).",
 server_on="Server: running (port 7778) - waiting for players",
 no_addr="No address found (X4MP_HOST_IP missing). Start X4 with the co-op launcher.",
 vpn_hint="Note: players outside your network need a VPN (WireGuard). The code contains this computer's VPN address.",
 code_label="Your code:", code_note="The code is valid until you restart X4. Give it to your co-op partner.",
 join_h="Join", code_desc="Lobby code", join_btn="Join",
 err_code="Invalid code. Format: XXXX-XXXX-XXXX",
 err_mods="The mods do not match. Compare the host's mod list with yours (below) and load the same extensions.",
 connecting="Connecting to %s ...",
 host_newgame="Hosting and joining work only through the X4 Koop launcher (pick your save there), not from this menu. This page shows the code and the mod list.",
 restart_msg="Saving your world. After about 10 seconds X4 reloads it as host (loading screen) - your code is shown below.",
 join_hint="To join: put the host's save as koop_start.xml.gz into your save folder first. Hosting works only inside a running game.",
 mods_h="Active mods in this game (%d, fingerprint %s)"),
49: dict(  # Deutsch
 koop="Koop", host_h="Hosten", host_btn="Koop-Spiel hosten",
 already="Dieses Spiel hostet bereits (Spielstand %s).",
 server_on="Server: gestartet (Port 7778) - wartet auf Mitspieler",
 no_addr="Keine Adresse gefunden (X4MP_HOST_IP fehlt). Starte X4 über das Koop-Startskript.",
 vpn_hint="Hinweis: Mitspieler außerhalb deines Netzes brauchen ein VPN (WireGuard). Der Code enthält die VPN-Adresse dieses Rechners.",
 code_label="Dein Code:", code_note="Der Code gilt, bis du X4 neu startest. Gib ihn deinem Mitspieler.",
 join_h="Beitreten", code_desc="Lobby-Code", join_btn="Beitreten",
 err_code="Ungültiger Code. Format: XXXX-XXXX-XXXX",
 err_mods="Die Mods sind nicht gleich. Vergleiche die Mod-Liste des Hosts mit deiner (unten) und lade dieselben Erweiterungen.",
 connecting="Verbinde mit %s ...",
 host_newgame="Hosten und Beitreten gehen nur über den Starter X4 Koop (dort den Spielstand wählen), nicht aus diesem Menü. Hier siehst du Code und Mod-Liste.",
 restart_msg="Deine Welt wird gespeichert. Nach etwa 10 Sekunden lädt X4 sie als Host neu (Ladebildschirm) - dein Code steht unten.",
 join_hint="Zum Beitreten: Den Spielstand des Hosts vorher als koop_start.xml.gz in deinen Speicherordner legen. Hosten geht nur im laufenden Spiel.",
 mods_h="Aktive Mods dieses Spiels (%d, Fingerabdruck %s)"),
33: dict(  # Français
 koop="Coop", host_h="Héberger", host_btn="Héberger une partie coop",
 already="Cette partie est déjà hébergée (sauvegarde %s).",
 server_on="Serveur : démarré (port 7778) - en attente de joueurs",
 no_addr="Aucune adresse trouvée (X4MP_HOST_IP manquant). Lancez X4 avec le lanceur coop.",
 vpn_hint="Remarque : les joueurs hors de votre réseau ont besoin d'un VPN (WireGuard). Le code contient l'adresse VPN de cet ordinateur.",
 code_label="Votre code :", code_note="Le code reste valable jusqu'au redémarrage de X4. Donnez-le à votre partenaire.",
 join_h="Rejoindre", code_desc="Code du salon", join_btn="Rejoindre",
 err_code="Code invalide. Format : XXXX-XXXX-XXXX",
 err_mods="Les mods ne correspondent pas. Comparez la liste de l'hôte avec la vôtre (ci-dessous) et chargez les mêmes extensions.",
 connecting="Connexion à %s ...",
 host_newgame="Depuis ce menu, le mod ne peut héberger qu'une NOUVELLE partie. Pour héberger votre sauvegarde : quittez X4 et utilisez le lanceur coop.",
 restart_msg="Saving your world. After about 10 seconds X4 reloads it as host (loading screen) - your code is shown below.",
 join_hint="To join: put the host's save as koop_start.xml.gz into your save folder first. Hosting works only inside a running game.",
 mods_h="Mods actifs dans cette partie (%d, empreinte %s)"),
34: dict(  # Español
 koop="Cooperativo", host_h="Alojar", host_btn="Alojar partida cooperativa",
 already="Esta partida ya está alojada (partida guardada %s).",
 server_on="Servidor: iniciado (puerto 7778) - esperando jugadores",
 no_addr="No se encontró dirección (falta X4MP_HOST_IP). Inicia X4 con el lanzador cooperativo.",
 vpn_hint="Nota: los jugadores fuera de tu red necesitan una VPN (WireGuard). El código contiene la dirección VPN de este equipo.",
 code_label="Tu código:", code_note="El código es válido hasta que reinicies X4. Dáselo a tu compañero.",
 join_h="Unirse", code_desc="Código de sala", join_btn="Unirse",
 err_code="Código no válido. Formato: XXXX-XXXX-XXXX",
 err_mods="Los mods no coinciden. Compara la lista del anfitrión con la tuya (abajo) y carga las mismas extensiones.",
 connecting="Conectando con %s ...",
 host_newgame="Desde este menú el mod solo puede alojar una partida NUEVA. Para alojar tu partida guardada: cierra X4 y usa el lanzador cooperativo.",
 restart_msg="Saving your world. After about 10 seconds X4 reloads it as host (loading screen) - your code is shown below.",
 join_hint="To join: put the host's save as koop_start.xml.gz into your save folder first. Hosting works only inside a running game.",
 mods_h="Mods activos en esta partida (%d, huella %s)"),
39: dict(  # Italiano
 koop="Co-op", host_h="Ospita", host_btn="Ospita partita co-op",
 already="Questa partita è già ospitata (salvataggio %s).",
 server_on="Server: avviato (porta 7778) - in attesa di giocatori",
 no_addr="Nessun indirizzo trovato (manca X4MP_HOST_IP). Avvia X4 con il launcher co-op.",
 vpn_hint="Nota: i giocatori fuori dalla tua rete hanno bisogno di una VPN (WireGuard). Il codice contiene l'indirizzo VPN di questo computer.",
 code_label="Il tuo codice:", code_note="Il codice è valido finché non riavvii X4. Dallo al tuo compagno.",
 join_h="Unisciti", code_desc="Codice lobby", join_btn="Unisciti",
 err_code="Codice non valido. Formato: XXXX-XXXX-XXXX",
 err_mods="Le mod non corrispondono. Confronta l'elenco dell'host con il tuo (sotto) e carica le stesse estensioni.",
 connecting="Connessione a %s ...",
 host_newgame="Da questo menu la mod può ospitare solo una NUOVA partita. Per ospitare il tuo salvataggio: chiudi X4 e usa il launcher co-op.",
 restart_msg="Saving your world. After about 10 seconds X4 reloads it as host (loading screen) - your code is shown below.",
 join_hint="To join: put the host's save as koop_start.xml.gz into your save folder first. Hosting works only inside a running game.",
 mods_h="Mod attive in questa partita (%d, impronta %s)"),
55: dict(  # Português (Brasil)
 koop="Co-op", host_h="Hospedar", host_btn="Hospedar jogo cooperativo",
 already="Este jogo já está hospedando (jogo salvo %s).",
 server_on="Servidor: iniciado (porta 7778) - aguardando jogadores",
 no_addr="Nenhum endereço encontrado (falta X4MP_HOST_IP). Inicie o X4 pelo iniciador cooperativo.",
 vpn_hint="Observação: jogadores fora da sua rede precisam de uma VPN (WireGuard). O código contém o endereço VPN deste computador.",
 code_label="Seu código:", code_note="O código vale até você reiniciar o X4. Passe-o ao seu parceiro.",
 join_h="Entrar", code_desc="Código da sala", join_btn="Entrar",
 err_code="Código inválido. Formato: XXXX-XXXX-XXXX",
 err_mods="Os mods não são iguais. Compare a lista do anfitrião com a sua (abaixo) e carregue as mesmas extensões.",
 connecting="Conectando a %s ...",
 host_newgame="Neste menu o mod só pode hospedar um jogo NOVO. Para hospedar seu jogo salvo: feche o X4 e use o iniciador cooperativo.",
 restart_msg="Saving your world. After about 10 seconds X4 reloads it as host (loading screen) - your code is shown below.",
 join_hint="To join: put the host's save as koop_start.xml.gz into your save folder first. Hosting works only inside a running game.",
 mods_h="Mods ativos neste jogo (%d, impressão digital %s)"),
48: dict(  # Polski
 koop="Koop", host_h="Hostuj", host_btn="Hostuj grę kooperacyjną",
 already="Ta gra już jest hostowana (zapis %s).",
 server_on="Serwer: uruchomiony (port 7778) - czeka na graczy",
 no_addr="Nie znaleziono adresu (brak X4MP_HOST_IP). Uruchom X4 przez program startowy koop.",
 vpn_hint="Uwaga: gracze spoza Twojej sieci potrzebują VPN (WireGuard). Kod zawiera adres VPN tego komputera.",
 code_label="Twój kod:", code_note="Kod jest ważny do ponownego uruchomienia X4. Przekaż go współgraczowi.",
 join_h="Dołącz", code_desc="Kod lobby", join_btn="Dołącz",
 err_code="Nieprawidłowy kod. Format: XXXX-XXXX-XXXX",
 err_mods="Mody się różnią. Porównaj listę hosta ze swoją (poniżej) i załaduj te same rozszerzenia.",
 connecting="Łączenie z %s ...",
 host_newgame="Z tego menu mod może hostować tylko NOWĄ grę. Aby hostować swój zapis: zamknij X4 i użyj programu startowego koop.",
 restart_msg="Saving your world. After about 10 seconds X4 reloads it as host (loading screen) - your code is shown below.",
 join_hint="To join: put the host's save as koop_start.xml.gz into your save folder first. Hosting works only inside a running game.",
 mods_h="Aktywne mody w tej grze (%d, odcisk %s)"),
7: dict(  # Русский
 koop="Кооп", host_h="Хостинг", host_btn="Создать кооперативную игру",
 already="Эта игра уже запущена как хост (сохранение %s).",
 server_on="Сервер: запущен (порт 7778) - ожидание игроков",
 no_addr="Адрес не найден (нет X4MP_HOST_IP). Запустите X4 через кооп-лаунчер.",
 vpn_hint="Примечание: игрокам вне вашей сети нужен VPN (WireGuard). Код содержит VPN-адрес этого компьютера.",
 code_label="Ваш код:", code_note="Код действует до перезапуска X4. Передайте его напарнику.",
 join_h="Присоединиться", code_desc="Код лобби", join_btn="Присоединиться",
 err_code="Неверный код. Формат: XXXX-XXXX-XXXX",
 err_mods="Моды не совпадают. Сравните список хоста со своим (ниже) и загрузите те же расширения.",
 connecting="Подключение к %s ...",
 host_newgame="Из этого меню мод может создать только НОВУЮ игру. Чтобы запустить своё сохранение: закройте X4 и используйте кооп-лаунчер.",
 restart_msg="Saving your world. After about 10 seconds X4 reloads it as host (loading screen) - your code is shown below.",
 join_hint="To join: put the host's save as koop_start.xml.gz into your save folder first. Hosting works only inside a running game.",
 mods_h="Активные моды в этой игре (%d, отпечаток %s)"),
90: dict(  # Türkçe
 koop="Koop", host_h="Sunucu ol", host_btn="Koop oyunu barındır",
 already="Bu oyun zaten barındırılıyor (kayıt %s).",
 server_on="Sunucu: çalışıyor (bağlantı noktası 7778) - oyuncular bekleniyor",
 no_addr="Adres bulunamadı (X4MP_HOST_IP eksik). X4'ü koop başlatıcısıyla çalıştırın.",
 vpn_hint="Not: ağınızın dışındaki oyuncuların VPN'e (WireGuard) ihtiyacı vardır. Kod, bu bilgisayarın VPN adresini içerir.",
 code_label="Kodunuz:", code_note="Kod, X4'ü yeniden başlatana kadar geçerlidir. Koop arkadaşınıza verin.",
 join_h="Katıl", code_desc="Lobi kodu", join_btn="Katıl",
 err_code="Geçersiz kod. Biçim: XXXX-XXXX-XXXX",
 err_mods="Modlar eşleşmiyor. Sunucunun mod listesini kendi listenizle (aşağıda) karşılaştırın ve aynı uzantıları yükleyin.",
 connecting="%s adresine bağlanılıyor ...",
 host_newgame="Bu menüden mod yalnızca YENİ bir oyun barındırabilir. Kaydınızı barındırmak için: X4'ü kapatın ve koop başlatıcısını kullanın.",
 restart_msg="Saving your world. After about 10 seconds X4 reloads it as host (loading screen) - your code is shown below.",
 join_hint="To join: put the host's save as koop_start.xml.gz into your save folder first. Hosting works only inside a running game.",
 mods_h="Bu oyundaki etkin modlar (%d, parmak izi %s)"),
81: dict(  # 日本語
 koop="協力プレイ", host_h="ホスト", host_btn="協力プレイをホストする",
 already="このゲームはすでにホスト中です（セーブ %s）。",
 server_on="サーバー: 起動中（ポート 7778）- 参加者を待っています",
 no_addr="アドレスが見つかりません（X4MP_HOST_IP がありません）。協力プレイ用ランチャーから X4 を起動してください。",
 vpn_hint="注意: ネットワーク外のプレイヤーには VPN（WireGuard）が必要です。コードにはこのコンピューターの VPN アドレスが含まれます。",
 code_label="あなたのコード:", code_note="コードは X4 を再起動するまで有効です。協力相手に伝えてください。",
 join_h="参加", code_desc="ロビーコード", join_btn="参加する",
 err_code="コードが無効です。形式: XXXX-XXXX-XXXX",
 err_mods="MOD が一致しません。ホストの MOD 一覧と自分の一覧（下）を比べ、同じ拡張機能を読み込んでください。",
 connecting="%s に接続しています ...",
 host_newgame="このメニューからは新規ゲームしかホストできません。セーブをホストするには、X4 を終了して協力プレイ用ランチャーを使ってください。",
 restart_msg="Saving your world. After about 10 seconds X4 reloads it as host (loading screen) - your code is shown below.",
 join_hint="To join: put the host's save as koop_start.xml.gz into your save folder first. Hosting works only inside a running game.",
 mods_h="このゲームで有効な MOD（%d 件、フィンガープリント %s）"),
82: dict(  # 한국어
 koop="협동", host_h="호스트", host_btn="협동 게임 호스트",
 already="이 게임은 이미 호스트 중입니다 (저장 파일 %s).",
 server_on="서버: 실행 중 (포트 7778) - 플레이어 대기 중",
 no_addr="주소를 찾을 수 없습니다 (X4MP_HOST_IP 없음). 협동 실행기로 X4를 시작하세요.",
 vpn_hint="참고: 네트워크 밖의 플레이어는 VPN(WireGuard)이 필요합니다. 코드에는 이 컴퓨터의 VPN 주소가 들어 있습니다.",
 code_label="내 코드:", code_note="코드는 X4를 다시 시작할 때까지 유효합니다. 협동 상대에게 알려 주세요.",
 join_h="참가", code_desc="로비 코드", join_btn="참가",
 err_code="잘못된 코드입니다. 형식: XXXX-XXXX-XXXX",
 err_mods="모드가 일치하지 않습니다. 호스트의 모드 목록과 내 목록(아래)을 비교하고 같은 확장 기능을 불러오세요.",
 connecting="%s에 연결하는 중 ...",
 host_newgame="이 메뉴에서는 새 게임만 호스트할 수 있습니다. 저장 파일을 호스트하려면 X4를 종료하고 협동 실행기를 사용하세요.",
 restart_msg="Saving your world. After about 10 seconds X4 reloads it as host (loading screen) - your code is shown below.",
 join_hint="To join: put the host's save as koop_start.xml.gz into your save folder first. Hosting works only inside a running game.",
 mods_h="이 게임의 활성 모드 (%d개, 지문 %s)"),
86: dict(  # 简体中文
 koop="合作", host_h="主持", host_btn="主持合作游戏",
 already="此游戏已在主持中（存档 %s）。",
 server_on="服务器：已启动（端口 7778）- 等待玩家",
 no_addr="未找到地址（缺少 X4MP_HOST_IP）。请通过合作启动器启动 X4。",
 vpn_hint="提示：你网络之外的玩家需要 VPN（WireGuard）。代码包含这台电脑的 VPN 地址。",
 code_label="你的代码：", code_note="代码在你重启 X4 之前有效。请把它告诉你的合作伙伴。",
 join_h="加入", code_desc="大厅代码", join_btn="加入",
 err_code="代码无效。格式：XXXX-XXXX-XXXX",
 err_mods="模组不一致。请对比主机的模组列表与你的列表（下方），并加载相同的扩展。",
 connecting="正在连接 %s ...",
 host_newgame="通过此菜单，模组只能主持新游戏。要主持你的存档：请退出 X4 并使用合作启动器。",
 restart_msg="Saving your world. After about 10 seconds X4 reloads it as host (loading screen) - your code is shown below.",
 join_hint="To join: put the host's save as koop_start.xml.gz into your save folder first. Hosting works only inside a running game.",
 mods_h="本游戏中已启用的模组（%d 个，指纹 %s）"),
88: dict(  # 繁體中文
 koop="合作", host_h="主持", host_btn="主持合作遊戲",
 already="此遊戲已在主持中（存檔 %s）。",
 server_on="伺服器：已啟動（連接埠 7778）- 等待玩家",
 no_addr="找不到位址（缺少 X4MP_HOST_IP）。請透過合作啟動器啟動 X4。",
 vpn_hint="提示：你網路之外的玩家需要 VPN（WireGuard）。代碼包含這台電腦的 VPN 位址。",
 code_label="你的代碼：", code_note="代碼在你重新啟動 X4 之前有效。請告訴你的合作夥伴。",
 join_h="加入", code_desc="大廳代碼", join_btn="加入",
 err_code="代碼無效。格式：XXXX-XXXX-XXXX",
 err_mods="模組不一致。請比對主機的模組清單與你的清單（下方），並載入相同的擴充。",
 connecting="正在連線到 %s ...",
 host_newgame="透過此選單，模組只能主持新遊戲。要主持你的存檔：請結束 X4 並使用合作啟動器。",
 restart_msg="Saving your world. After about 10 seconds X4 reloads it as host (loading screen) - your code is shown below.",
 join_hint="To join: put the host's save as koop_start.xml.gz into your save folder first. Hosting works only inside a running game.",
 mods_h="本遊戲中已啟用的模組（%d 個，指紋 %s）"),
}

def lua_str(s):
    return '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'

keys = list(S[EN].keys())
for lang, d in S.items():
    assert set(d) == set(keys), (lang, set(keys) ^ set(d))
    # gleiche Platzhalter in allen Sprachen
    for k in keys:
        assert re.findall(r'%[sd]', d[k]) == re.findall(r'%[sd]', S[EN][k]), (lang, k)

out = ["-- SPRACHEN-BEGIN (erzeugt von tools/sprachen.py - nicht von Hand aendern)", "local TR = {"]
for lang, d in S.items():
    out.append(f"  [{lang}] = {{")
    for k in keys:
        out.append(f"    {k} = {lua_str(d[k])},")
    out.append("  },")
out.append("}")
out.append("-- SPRACHEN-ENDE")
block = "\n".join(out)

p = sys.argv[1]
s = open(p, encoding="utf-8").read()
if "-- SPRACHEN-BEGIN" in s:
    s = re.sub(r"-- SPRACHEN-BEGIN.*?-- SPRACHEN-ENDE", lambda m: block, s, flags=re.S)
else:
    raise SystemExit("Marker fehlt in " + p)
open(p, "w", encoding="utf-8").write(s)
print("Sprachen:", len(S), "Schluessel:", len(keys))
