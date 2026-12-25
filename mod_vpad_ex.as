;----------------------------------------------------------------
; バーチャルパッドモジュール / onitama 2023
;  使用に関する制限はありません。ご自由にお使いください。
; expantion / ze-na 2025-2026
; -タッチパッド（複数同時入力）への対応
; -サムエリアによる斜め入力などの対応
; -ダブルパッド（DPAD入力x2）への対応
; -拡張パッド配置設定の追加
; -ボタンアイコンの拡縮対応
;----------------------------------------------------------------

;拡張版の画像がない場合、以下をコメント
#define global _use_expcel		;拡張セル使用
;#define global _use_cel32		;32x32pxセル使用

;ボタンID予約
#define global VPAD_ID_UP		0	;↑
#define global VPAD_ID_DOWN		1	;↓
#define global VPAD_ID_LEFT		2	;←
#define global VPAD_ID_RIGHT	3	;→
#define global VPAD_ID_CIRCLE	4	;○
#define global VPAD_ID_CROSS	5	;×
#define global VPAD_ID_TRIANGLE	6	;△
#define global VPAD_ID_CHECK	7	;レ
#define global VPAD_ID_UP2		8	;↑
#define global VPAD_ID_DOWN2	9	;↓
#define global VPAD_ID_LEFT2	10	;←
#define global VPAD_ID_RIGHT2	11	;→
#define global VPAD_ID_BACK		12	;戻る
#define global VPAD_ID_LIST		13	;リスト
#define global VPAD_ID_INFO		14	;情報

;アイコンセル番号
#define global VPAD_ICO_CIRCLE	1
#define global VPAD_ICO_CROSS	2
#define global VPAD_ICO_TRIANGLE	3
#define global VPAD_ICO_CHECK	4
#define global VPAD_ICO_UP		5
#define global VPAD_ICO_RIGHT	6
#define global VPAD_ICO_DOWN	7
#define global VPAD_ICO_LEFT	8
#define global VPAD_ICO_BACK	8		;兼用
#ifdef _use_expcel
#define global VPAD_ICO_PLUS	9		;拡張セル
#define global VPAD_ICO_MINUS	10		;拡張セル
#define global VPAD_ICO_PLAY	11		;拡張セル
#define global VPAD_ICO_PAUSE	12		;拡張セル
#define global VPAD_ICO_STOP	13		;拡張セル
#define global VPAD_ICO_SQUARE	13		;拡張セル(兼用)
#define global VPAD_ICO_LIST	14		;拡張セル
#define global VPAD_ICO_INFO	15		;拡張セル
#define global VPAD_ICO_BLANK	16		;拡張セル
#endif

#module "_vpad"

#define MAX_STKBIT	18
#define MAX_SLOT	16
#ifdef _use_expcel
#ifndef _use_cel32
#define FN_CELIMG "vpad_ex.png"
#define SIZ_BUTTON	64
#else
#define FN_CELIMG "vpad32_ex.png"
#define SIZ_BUTTON	32
#endif
#define MAX_BUTTON	16
#else
#define FN_CELIMG "vpad.png"
#define MAX_BUTTON	8
#endif

#deffunc hspvpad_init int _p1, int _p2, int _p3, int _p4, int _p5, int _p6, int _p7, int _p8

	;	バーチャルパッドの初期化
	;	hspvpad_init p1,p2
	;	p1 : パッド画像を格納するバッファID
	;					-1=画像設定しない(再配置したい時用)
	;	p2 : パッド配置(1=左PAD/2=上PAD/4=移動のみ)
	;					-1=配置なし初期化、p7使用時はp2無効
	;	p3 : X方向オフセット
	;	p4 : Y方向オフセット
	;	p5 : X方向サイズ(0=デフォルト)
	;	p6 : Y方向サイズ(0=デフォルト)
	;	p7 : パッド拡張ビット(0=拡張せずp2を使用)
	;	p8 : ボタンの拡大率(p7使用時、100=等倍)
	;
	celsz=SIZ_BUTTON
	if _p1>=0{			;画面再配置用(p1=-1)
		vpbuf=_p1
		if vpbuf=0 : vpbuf=ginfo(25)
		celload FN_CELIMG,vpbuf
		celdiv vpbuf,celsz,celsz
	}
	;入力キー表示用3文字テーブル(18入力)
	;←↑→↓がJSDishにて文字化けするので英語表記に変更
	stktbl="LF>UP>RI>DN>SPCENTCTRESCLBTRBTTAB[Z][X][C][A][W][D][S]"
	if _p2<0:return 0		;セルのみ初期化用(p2=-1)
	;
	hspvpad_layout _p2, _p3, _p4, _p5, _p6, _p7, _p8
	return 0


#deffunc hspvpad_layout int _p1, int _p2, int _p3, int _p4, int _p5, int _p6, int _p7

	;	バーチャルパッドの配置（画面切り替えによる再配置用）
	;	hspvpad_layout p1,p2,p3,p4,p5,p6,p7
	;	p1 : パッド配置(既存機能、p7使用時無効)
	;	p2 : X方向オフセット
	;	p3 : Y方向オフセット
	;	p4 : X方向サイズ(0=デフォルト)
	;	p5 : Y方向サイズ(0=デフォルト)
	;	p6 : パッド拡張ビット(0=拡張せずp1を使用)
	;		既定アイコンはhspvpad_stickで個別に差し替え可能
	;		0から31(bit0-4)=拡張レイアウト
	;		0=(拡張なし、p2を使用)4方向＋4ボタン
	;		16=4方向＋4ボタン(十字配置)
	;		1=4方向＋1ボタン(右中央)
	;		2=4方向＋2ボタン(並列配置)
	;		3=4方向＋3ボタン(並列配置)
	;		4=LR方向＋4ボタン(十字配置)
	;		5=LR方向＋1ボタン(右中央)
	;		6=LR方向＋2ボタン(並列配置)
	;		7=LR方向＋3ボタン(並列配置)
	;		8=UD方向＋4ボタン(十字配置)
	;		9=UD方向＋1ボタン(右中央)
	;		10=UD方向＋2ボタン(並列配置)
	;		11=UD方向＋3ボタン(並列配置)
	;		12=4ボタン並列均等(方向なし、汎用ボタン、横幅を等分)
	;		13=1ボタン中央(方向なし、汎用ボタン)
	;		14=2ボタン均等(方向なし、汎用ボタン、横幅を等分)
	;		15=3ボタン並列均等(方向なし、汎用ボタン、横幅を等分)
	;		17=4方向中央
	;		18=LR方向中央（ページ戻り送り）
	;		19=UD方向中央（ページ進み戻り）
	;		20=4方向ダブルパッド(左=A,W,D,S/右=カーソル)
	;		21=UD方向（左）＋LR方向（右）
	;		22-31=操作系表示なし
	;		32(bit5)=戻るボタン（左上端）
	;		64(bit6)=リストボタン（右上端）
	;		128(bit7)=情報ボタン（右上端、リストがあればその下）
	;		256(bit8)=サムエリア等倍(斜め同時押し対応)
	;		512(bit9)=タッチ表示(サークルとキーの表示)
	;		1024(bit10)=左右反転(既存機能、中央12～18は無効)
	;		2048(bit11)=左右どちらかのみ(既存機能)
	;		4096(bit12)=操作/UIの上下反転(既存機能)
	;	p7 : ボタンの拡大率(p7使用時、100=等倍)
	;
	if vpbuf=0:return -1	;未初期化
	vppos=_p1:vppex=_p6
	sx=_p4:if sx=0 : sx=ginfo_sx
	sy=_p5:if sy=0 : sy=ginfo_sy
	if vppex=0{zm=100
	}else:zm=_p7:if zm<=0:zm=100
	zoom=0.01*zm
	vpbsz=int(zoom*celsz):vpbsz2=vpbsz/2
	vpta=vpbsz2/2:if vppex&256:vpta=vpbsz2
	;
	vpkey=0
	vpmax=MAX_SLOT
	dim vp_key,MAX_SLOT
	dim vp_id,MAX_SLOT
	dim vp_x,MAX_SLOT
	dim vp_y,MAX_SLOT
	;hspvpad_addkeyでの配置を固定でセットする
	vp_key(0)=2,8,1,4,2048,8192,4096,16,32768,131072,16384,65536,128,1024,32
#ifdef _use_expcel
	;vp_id(0)=4,6,7,5,0,1,2,12,4,6,7,5,7,13,14	;PSボタン配置
	vp_id(0)=4,6,7,5,0,1,2,3,4,6,7,5,7,13,14	;既定配置
#else
	vp_id(0)=4,6,7,5,0,1,2,3,4,6,7,5,7,0,2
#endif
	repeat MAX_SLOT:vp_x(cnt)=-1:loop	;全ボタン非表示
	;
	lyt=vppex&31:if lyt>21:goto *skip_layout
	mirr=0:bflip=0:showa=1:showb=1:vtop=0
	if vppex=0 {
		exp_on=0
		if vppos&1:mirr=1
		if vppos&2:vtop=1
		if vppos&4:showb=0
	}else{
		exp_on=1
		if lyt=16:lyt=0
		if vppex&4096:vtop=1
		if vppex&2048{
			if vppex&1024{ showa=0 }else{ showb=0 }
		}else{
			if vppex&1024:mirr=1:bflip=1
		}
	}
	if (lyt>=12)&(lyt<=18):mirr=0:bflip=0:showa=1:showb=1
	xl=vpbsz2+_p2
	xr=sx-vpbsz*3-vpbsz2-_p2
	xc=(sx-vpbsz*3)/2+_p2
	if mirr{xa=xr:xb=xl}else:xa=xl:xb=xr
	if vtop:py=vpbsz+vpbsz2 :else:py=sy-vpbsz*2-vpbsz2
	py+=_p3
	;
	;操作系レイアウト
	if lyt<12 {
		dk=lyt/4:bn=lyt\4
		if showa {
			if dk=0:hspvpad_set_dpad xa,0,0
			if dk=1:hspvpad_set_dpad xa,0,1
			if dk=2:hspvpad_set_dpad xa,0,2
		}
		if showb {
			pt=vpbsz+vpbsz2
			if bn=0{hspvpad_set_btn4 xb,bflip
			}else:if bn=1{hspvpad_set_btnrow xb+vpbsz,1,bflip,pt
			}else:if bn>=2{
				bx0=xb+vpbsz*3-((bn-1)*pt+vpbsz):if bflip:bx0=xb
				hspvpad_set_btnrow bx0,bn,bflip,pt
			}
		}
	}else:if (lyt=12)|(lyt=14)|(lyt=15){
		bnn=4:if lyt=14:bnn=2:else:if lyt=15:bnn=3
		pt=sx/bnn
		hspvpad_set_btnrow pt/2-vpbsz2+_p3,bnn,0,pt
	}else:if lyt=13{hspvpad_set_btnrow xc+vpbsz,1,0,vpbsz
	}else:if lyt=17{hspvpad_set_dpad xc,0,0
	}else:if lyt=18{hspvpad_set_dpad xc,0,1
	}else:if lyt=19{hspvpad_set_dpad xc,0,2
	}else:if lyt=20{
		if showa:hspvpad_set_dpad xa,8,0
		if showb:hspvpad_set_dpad xb,0,0
	}else:if lyt=21{
		if showa:hspvpad_set_dpad xa,0,2
		if showb:hspvpad_set_dpad xb,0,1
	}
	;
*skip_layout
	;UI系ボタン(戻る/リスト/情報)
	if vtop{uiy=sy-vpbsz-vpbsz2:uid=0-vpbsz-vpbsz2
	}else:uiy=vpbsz2:uid=vpbsz+vpbsz2
	if vppex&32:hspvpad_set VPAD_ID_BACK,vpbsz2,uiy
	if vppex&64:hspvpad_set VPAD_ID_LIST,sx-vpbsz-vpbsz2,uiy
	iy=uiy:if vppex&64:iy+=uid
	if vppex&128:hspvpad_set VPAD_ID_INFO,sx-vpbsz-vpbsz2,iy
	return 0


;#deffunc hspvpad_addkey int _p1, int _p2, int _p3, int _p4

	;	ボタンの配置(内部用)
	;vp_x(vpmax)=_p1
	;vp_y(vpmax)=_p2
	;vp_key(vpmax)=_p3
	;vp_id(vpmax)=_p4
	;vpmax++
	;return	


#deffunc hspvpad_set int _p1, int _p2, int _p3

	;	バーチャルパッドのボタン位置調整
	;	hspvpad_set p1,p2,p3
	;	p1 : ボタンID(0=上/1=下/2=左/3=右/4=○/5=×/6=△/7=チェック
	;		8=上2/9=下2/10=左2/11=右2/12=戻る/13=リスト/14=情報
	;	p2 : X位置(絶対座標) (マイナス値の場合は表示なし)
	;	p3 : Y位置(絶対座標)
	;
	if vpmax=0:return -1	;未初期化
	vp_x(_p1)=_p2
	vp_y(_p1)=_p3
	return 0


#deffunc hspvpad_set_dpad int _p1, int _p2, int _p3

	;	4方向グループの配置(内部用)
	;	p1 : グループ左端X
	;	p2 : 先頭ボタン(0 or 8)
	;	p3 : 0=4方向/1=LR/2=UD
	;
	if _p3!1{
		;UD方向グループの配置
		hspvpad_set _p2,_p1+vpbsz,py-vpbsz
		hspvpad_set _p2+1,_p1+vpbsz,py+vpbsz
	}
	if _p3!2{
		;LR方向グループの配置
		hspvpad_set _p2+2,_p1,py
		hspvpad_set _p2+3,_p1+vpbsz*2,py
	}
	return


#deffunc hspvpad_set_btn4 int _p1, int _p2

	;	4ボタン十字配置(内部用)
	;	p1 : グループ左端X
	;	p2 : 1=左右反転
	;
	bx1=_p1:bx2=_p1+vpbsz*2
	if _p2:bx1=bx2:bx2=_p1
	hspvpad_set VPAD_ID_CIRCLE,bx2,py
	hspvpad_set VPAD_ID_CHECK,bx1,py
	hspvpad_set VPAD_ID_TRIANGLE,_p1+vpbsz,py-vpbsz
	hspvpad_set VPAD_ID_CROSS,_p1+vpbsz,py+vpbsz
	return


#deffunc hspvpad_set_btnrow int _p1, int _p2, int _p3, int _p4

	;	ボタン並列配置(内部用)
	;	p1 : 列の左端X
	;	p2 : ボタン数(1-4)
	;	p3 : 1=並び順反転
	;	p4 : ボタン間隔(左端同士の距離)
	;
	repeat _p2
		s=_p2-1-cnt:if _p3:s=cnt
		hspvpad_set VPAD_ID_CIRCLE+s,_p1+_p4*cnt,py
	loop
	return


#deffunc hspvpad_stick int _p1, int _p2, int _p3

	;	バーチャルパッドのキー置き換え
	;	hspvpad_stick p1,p2
	;	p1 : ボタンID(hspvpad_setと同じ)
	;	p2 : キー値(stick命令のキー情報値、0=変更しない)
	;	p3 : アイコンのセル番号(VPAD_ICO_*、0=変更しない)
	;
	if vpmax=0:return -1	;未初期化
	if _p2>=1 : vp_key(_p1)=_p2
	if _p3>=1 : vp_id(_p1)=_p3-1
	return 0


#deffunc hspvpad_key var _p1, int _p2

	;	バーチャルパッドのキー処理
	;	hspvpad_key var
	;	p1 = stickで値を取得した変数名
	;	p2 = 非トリガータイプキー指定(stick命令参照)
	;		p2有効はボタン拡張ビット(p7)利用時のみ
	;
	if vpmax=0:return -1	;未初期化
#ifdef _hsp3dish
	;Dishは接点すべてチェック
	mtlist touchid:num=stat
	repeat num
		id=touchid(cnt):mtinfo touch,id
		t=touch(0):x=touch(1):y=touch(2)
		if t{
		    repeat vpmax
			x1=vp_x(cnt)
			if x1>=0 {
				x1=x1+vpbsz2-x:y1=vp_y(cnt)+vpbsz2-y
				if (x1*x1+y1*y1)<=(vpbsz*(vpta*2)) {
					_p1|=vp_key(cnt)
				}
			}
		    loop
		}
	loop
#else
	;無印はマウス操作＋左クリック
	if _p1&$100 {
	x=mousex:y=mousey
	    repeat vpmax
		x1=vp_x(cnt):x2=x1+vpbsz
		if x1>=0 {
			;マウス操作もサムエリア対応する
			x1=x1+vpbsz2-x:y1=vp_y(cnt)+vpbsz2-y
			if (x1*x1+y1*y1)<=(vpbsz*(vpta*2)) {
				_p1|=vp_key(cnt)
			}
		}
	    loop
	}
#endif
	;タッチはキーとは異なるのでstick同様にトリガ処理を行う
	if exp_on{
		vptrg=(_p1^vppre)&_p1:vppre=_p1:_p1=vptrg|(_p1&_p2)
	}
	vpkey=_p1
	return 0

#deffunc hspvpad_put int _p1, int _p2

	;	バーチャルパッドの表示処理
	;	hspvpad_put p1
	;	p1 : 強制ONを行うkey値
	;
	if vpmax=0:return -1	;未初期化
	i=vpkey|_p1
	gmode 3,,,128
	repeat vpmax
		x=vp_x(cnt)
		if x>=0 {
			pos x,vp_y(cnt)
			j=vp_id(cnt):if i&vp_key(cnt) : j+=MAX_BUTTON
			celput vpbuf,j,zoom,zoom
			if vppex&512{
				strk="":k=cnt
				repeat MAX_STKBIT
					if vp_key(k)&(1<<cnt):strk=strmid(stktbl,cnt*3,3)
				loop
				rgbcolor $ffff:pos x,vp_y(cnt):mes strk
				if j>=MAX_BUTTON{
					rgbcolor $ff:circle x,vp_y(cnt),x+vpbsz,vp_y(cnt)+vpbsz,0
				}
			}
		}
	loop
	if vppex&512{
#ifdef _hsp3dish
		;Dishは接点すべてチェック
		mtlist touchid:num=stat
		repeat num
			id=touchid(cnt):mtinfo touch,id
			t=touch(0):x=touch(1):y=touch(2)
			if t{
				rgbcolor $ffff:circle x-vpta,y-vpta,x+vpta,y+vpta,0
				rgbcolor $ffff00:circle x-vpbsz,y-vpbsz,x+vpbsz,y+vpbsz,0
				px=x-vpbsz:if px<0:px=x+vpta
				py=y-vpbsz:if py<0:py=y+vpta
				rgbcolor $ffff:pos px,py:mes strf("#%d[%d,%d]",id+1,x,y)
			}
		loop
#else
		;無印はマウス操作＋左クリック
		x=mousex:y=mousey
		rgbcolor $ffff:circle x-vpta,y-vpta,x+vpta,y+vpta,0
		stick t,256
		if t&256{
			rgbcolor $ffff00:circle x-vpbsz,y-vpbsz,x+vpbsz,y+vpbsz,0
		}
		px=x-vpbsz:if px<0:px=x+vpta
		py=y-vpbsz:if py<0:py=y+vpta
		rgbcolor $ffff:pos px,py:mes strf("[%d,%d]",x,y)
#endif
	}
	return 0

#global

