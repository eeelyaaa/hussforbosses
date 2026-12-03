# M7.5 creature import (orchestrator, 2026-12-02 ~20:00 local)

Route: Studio File > Import, preset **Studio Default**, Creator **Huss for Bosses** (14 files through the Import Queue, `z7_t6_neon` alone after: the picker queued 14 of the 15 names). Read back with `MarketplaceService:GetProductInfo`: **78 meshes, all `Group:432262304`**; one shared texture **108460924455373** (`m75-atlas.png`), `Group:432262304`.
The 15 imported Models are in `ServerStorage.BossScratch` (moved from Workspace by the orchestrator). The place is NOT saved since the import. Not wired: `Skins/*/Models.lua` rows and SetupBosses are M75-SETUP (W2). MeshPart Color/Material not set yet (setup script: white, SmoothPlastic; `_Neon` meshes Material Neon).
On screen: NOT looked at yet in Studio (size beside an avatar, colours, Neon reading amber).

| Model | Mesh ids |
|---|---|
| z7_t1_atlas | Body 82610208642512, FistL 83526061299983, FistR 84926620832265, Head 109242714275948, LegL 133936255881444, LegR 70751729878856 |
| z7_t1b_atlas | Body 88486827855624, FistL 135685954008016, FistR 94778850980940, Head 89040708245479, Sig 120446646234576 |
| z7_t2_atlas | Body 72514205778184, FistL 114272254898159, FistR 139901254987028, Head 94518009778853, LegL 126021663652537, LegR 108693866455825 |
| z7_t2b_atlas | Body 135815307283019, FistL 78047124284213, FistR 140701953778810, Head 99476341032814, WingL 130445897852021, WingR 139965012715747 |
| z7_t3_atlas | Body 102118951079644, FistL 115355412026104, FistR 133579084088513, Head 81101572092140, LegL 93225637018405, LegR 103105854802989, TailA 140022086840101, TailB 134719695084138 |
| z7_t3b_atlas | Body 119866322906360, FistL 83006498663748, FistR 97505392571439, Head 108540250588846, LegL 104225757830836, LegR 105757759245731, Sig 119105469049837 |
| z7_t3b_neon | Sig_Neon 88152687771390 |
| z7_t4_atlas | Body 140429079404034, FistL 137229846801936, FistR 129681914467838, Head 127527087324714, LegL 74631345278553, LegR 133442404646601 |
| z7_t4b_atlas | Body 78042545694285, FistL 98853666014260, FistR 111089831214456, Head 86575952116421, LegL 123591567201016, LegR 110303642828023, TailA 101964943355255, TailB 78492966130747 |
| z7_t4b_neon | Body_Neon 75600081687275, TailB_Neon 138867899286246 |
| z7_t5_atlas | Body 77396035921198, FistL 73837769530383, FistR 116781360292177, Head 109897239668359, LegL 85029579296219, LegR 80132256123661, Upper 92753888143809 |
| z7_t5_neon | Body_Neon 87372894350028, Upper_Neon 104455834894457 |
| z7_t6_atlas | Body 102742182628052, FistL 135676252781521, FistR 107144293184775, Head 140393216078436, LegL 118044502101753, LegR 119789666184835 |
| z7_t6_neon | Body_Neon 109337401041759, Head_Neon 83018787705145 |
| sp_scrap_atlas | Body 81584169026738, FistL 115454640925138, FistR 122007255951617, Head 81119037222773, TailA 105107590874982, TailB 112813500220533 |
