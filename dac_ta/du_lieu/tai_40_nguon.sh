#!/usr/bin/env bash
# Tải thư mục supabase/migrations của 40 nguồn (tập thử), đúng commit đã ghim.
# Cách dùng:  bash tai_40_nguon.sh [thư_mục_đích]      (mặc định: ./nguon)
# Cần: git (bản 2.25 trở lên). Không cần tài khoản GitHub.
# Nguồn đã có trong thư mục đích thì bỏ qua. Nguồn 14 và 40 không còn trên GitHub: lấy từ kho dữ liệu chung.
OUT="${1:-nguon}"
export GIT_TERMINAL_PROMPT=0     # kho không còn thì báo lỗi luôn, đừng hỏi tên đăng nhập
mkdir -p "$OUT"
ok=0; fail=0
while read -r stt repo sha; do
  [ -z "$stt" ] && continue
  dest="$OUT/$(printf '%02d' "$stt")_${repo//\//__}/$sha"
  if [ -d "$dest/supabase/migrations" ]; then
    echo "[$stt] đã có: $repo"; ok=$((ok+1)); continue
  fi
  rm -rf "$dest"; mkdir -p "$dest"
  if git -C "$dest" init -q \
     && git -C "$dest" remote add origin "https://github.com/$repo.git" \
     && git -C "$dest" sparse-checkout set --no-cone supabase/migrations \
     && git -C "$dest" fetch -q --depth 1 --filter=blob:none origin "$sha" \
     && git -C "$dest" checkout -q FETCH_HEAD; then
    n=$(ls "$dest/supabase/migrations"/*.sql 2>/dev/null | wc -l)
    echo "[$stt] OK  $repo @ ${sha:0:10}: $n file .sql"; ok=$((ok+1))
  else
    echo "[$stt] LỖI $repo @ $sha (kho bị xóa hoặc không truy cập được?)"; fail=$((fail+1))
    rm -rf "$(dirname "$dest")"
  fi
done <<'LIST'
1 sczapuchlak/Muse-app ce290db4b17f2cfe9691b49c7dd9b58c6a1bcca3
2 jnvillegas/heal-path-cloud e29632e80060296cb9b074b197cedbc7f70d06dc
3 igoryuzo/bankr-demo ddfb7a60fcb84231b0630f9288b237a1f8c64d86
4 Scan-Go/mobile-ionic 3975b9bdc73e37a423664420d877ce6452bde792
5 AnupamXcode/securehome a20372eb680921a98e7b47f8a34e7094827538b5
6 TsarPrince/simplyfi-supabase fd14ec82f7ccfd0dcd6b1115afcad378b1dee524
7 suncoast-soft/Data-Removal-SaaS-Frontend fde0adf60076ec6e26584613262a116e89752d11
8 sellspay/sellspay-project fd82c44f64a02997b5584785d581702742837d40
9 chiragkhatri19/trova 082f10a694d5882944e01b03c943fa01093cef71
10 meloShaya/insteltech a9681c9a718c79261b361db2ae14da432059b8f9
11 ydg06081/online_cafe 66c22c2945ecda7ecf2c2c67ddb5b3e3a765c33e
12 merveealpay/agentguard-starter 1620ee72c1fb75fac06ea470394f3160438f617f
13 almeidagabriel01/proops-financial 91fee5af32a78eb3bab6643a6ed934a9b5c04ad2
14 aiprojectmanagersznurowski-afk/silver_care a07be0d6eded6bdeeecfa2fb7d3a8dfc91682f59
15 ashemag/labs-hearth-ai e3a62d3703706dad7e3d62903049e14f975e5932
16 sujoy-saha/autocom fcfbcc3e8e692b0c2473c9d7c981708a65f4f3a4
17 amir1sahbeni/swappfit-final a510354e0b127d07cbe8f50724a287ded910acb4
18 liamcrettol/rerolled ceaa521aa9cc64ddc7d9bb3e612f8c4029ff85d2
19 duedev/DueBack 1ba49894e2140ed7a3162451990835f5fd2e5585
20 fefunabashi-design/ei-ai-jagador-go-67114599 0ba7c0c0a186ce760988b270e022d57ee772d07f
21 engyoussefrehab-cmyk/yos-art-hub 691f0489c1ac9e21605ca4fc51265c2ed0cf0ffa
22 danjaii/SPM-T5 48396214b21105fe35032fb7b5fbd64b24b2e39c
23 ericbarbosajr/article-generator 388b1db265093c117e00d4649e48b2dde2b1ff0a
24 aman73550/Reelanylizer-Codespace c2a84beeb0522d98d5535688e7b4c84a466dcf5e
25 reutki/agile_simulator 9cae757274d0f1b149f058c1e5cce3acf71129a4
26 JessTheGPT/TEAIMS dfcc33d7b4a6ce42766bfd854e4a23aeba8b0d75
27 aashrithgade5-oss/alchemylabsv1 ba478a0e5e6035417f4aa6611e852e3addb68ece
28 jerrysh143/yomora-596c84d8 16f140143eb712bccc3a9c52b8aacf838869ed75
29 sptech-consulting/pos.graduacao.cms d367710d16699a6fd669d61a8b464d7e1f0ab90c
30 konoci225/schedule-flow-85 a989231e99cee832f8a32024255ca593ca39808f
31 MuhammedKpln/scan-and-go 682a84ddcbd41f057a27261c615b67e045a34e85
32 dennyden123/GoSphere abbc4ee5997ba8d00c0e959c477e9fb6b15f6632
33 AngeloMarcos/whats-send-spark eea390c30141db3ee212aa9ea4d7c5b854e0c176
34 riccardopirani/suppluchainsass 560dd2d066272ee2f04b0171741e9586c011aaff
35 khairyKY/kais-flow 00eca11db981fcf7c807fe2508cd180c4b99a97a
36 FintanMi/lush-analytics 610373b045579161a3f5f0ea85607a9385b0528d
37 nandoesporte/gut-59 c9c919240cd2d773f4dfb1542b63087e28513020
38 Cyrax321/pippzo 24e21bd5fec9338cb6ee17e9569281cb07f23a88
39 MaikeSouzaL/ConnectCursos 27596d255144f0b2fe527c6a67ea0c10ab8d7f5c
40 RohanSharmazx/bahibar 488edc7935b7479448ee0e8cd0f6dd1044179caa
LIST
echo "Xong: $ok nguồn tải được, $fail nguồn lỗi. Thư mục: $OUT"
