"""Build the workbook catalog from the archived Flutter cards and authored units.
Run from the repository root. Pillow renders the archived emoji pictures.
"""
import json, math, re, subprocess
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
ROOT = Path(__file__).resolve().parents[1]
def old(path):
    return subprocess.check_output(['git','show','690dbb8:'+path], cwd=ROOT, text=True)
source = old('lib/features/learning/data/learning_content.dart')
fontdir = ROOT/'godot/art/workbook'
fontdir.mkdir(exist_ok=True)
(fontdir/'Jua.ttf').write_bytes(subprocess.check_output(['git','show','690dbb8:assets/fonts/Jua-Regular.ttf'],cwd=ROOT))
(fontdir/'OFL.txt').write_text(old('assets/fonts/OFL.txt'))
emoji_font = ImageFont.truetype('/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf',109)
items={}
voices={}
def voice(text,lang='ko'):
    import hashlib
    key='wb_'+hashlib.sha1((lang+text).encode()).hexdigest()[:12]
    voices[key]=[text,lang]
    return key
def item(key,label,pic,symbol='',name='',language='ko'):
    image=Image.new('RGBA',(160,160))
    draw=ImageDraw.Draw(image)
    draw.text((80,80),pic,font=emoji_font,anchor='mm',embedded_color=True)
    image.save(fontdir/(key+'.png'))
    items[key]=dict(label=label,picture=key,symbol=symbol,voice=voice(name or label,language))
    return key
hangul = re.findall(r"\('([^']+)', '([^']+)', '([^']+)', '([^']+)'\)",source.split('final learningItems')[1].split('].map')[0])
for n,(symbol,name,example,pic) in enumerate(hangul):
    item('h'+str(n),example,pic,symbol,name)
english = re.findall(r"\('([A-Z])', '([^']+)', '([^']+)'\)",source)
translations='사과 공 고양이 강아지 달걀 물고기 염소 모자 이글루 잼 연 사자 달 둥지 오렌지 돼지 여왕 토끼 해 거북 우산 자동차 물 여우 요요 얼룩말'.split()
for (letter,word,pic),ko in zip(english,translations):
    key=item('e'+letter,word.lower(),pic,letter,word,'en')
    items[key]['ko']=voice(ko)
    items[key]['lower']=letter.lower()
    items[key]['letter_voice']=voice(letter,'en')
for k,l,p in [('ball','공','⚽'),('hat','모자','🎩'),('apple','사과','🍎'),('banana','바나나','🍌'),('pear','배','🍐'),('bag','가방','🎒'),('tree','나무','🌳'),('butterfly','나비','🦋'),('cat','고양이','🐈'),('dog','강아지','🐕'),('bread','빵','🍞'),('cookie','쿠키','🍪'),('star','별','⭐'),('carrot','당근','🥕'),('sock','양말','🧦'),('strawberry','딸기','🍓')]:
    item(k,l,p,l)
items['banana']['ko']=items['banana']['voice']
items['banana']['english_voice']=voice('Banana!','en')
for n in range(21):
    item('n'+str(n),str(n),'🍎',str(n),['영','일','이','삼','사','오','육','칠','팔','구','십','십일','십이','십삼','십사','십오','십육','십칠','십팔','십구','이십'][n])
routes={}
def unit(age,menu,title,mode,keys,**kw):
    a=routes.setdefault(f'{age}_{menu}',[])
    entry=dict(id=f'{age}-{menu}-{len(a)+1:02}',title=title,mode=mode,items=keys,**kw)
    entry['prompt_voice']=voice(entry.get('prompt',title))
    a.append(entry)
# All twenty routes have three complete units. A unit has introduction, action and review.
unit(2,'hangul','공','explore',['ball'],prompt='공을 톡! 데굴데굴 굴려 볼까?')
unit(2,'hangul','모자','explore',['hat'],prompt='모자야! 한 번 써 볼까?')
unit(2,'hangul','사과','explore',['apple'],prompt='사과를 꺼내 볼까?')
unit(3,'hangul','가방과 모자','choose',['bag','hat'],target='hat',prompt='모자를 찾아서 모모에게 줄래?')
unit(3,'hangul','나무와 나비의 나','match',['tree','butterfly'],target='나',options=['나','모'],prompt='나무, 나비. 앞에 같은 나가 있네!')
unit(3,'hangul','사과 이름표','match',['apple','hat'],target='사과',options=['사과','모자'],prompt='사과에 이름표를 붙여 볼까?')
unit(4,'hangul','기역과 가방','match',['h0'],target='ㄱ',options=['ㄱ','ㄴ'],prompt='가방의 가에 기역이 있네!')
unit(4,'hangul','아와 오','match',['h14','h16'],target='ㅏ',options=['ㅏ','ㅗ'],prompt='아, 오! 아와 같은 모음을 찾아볼까?')
unit(4,'hangul','가와 나','compose',['h24','h25'],parts=['ㄱ','ㅏ'],target='가',options=['ㄱ','ㄴ','ㅏ'],prompt='기역이랑 아를 붙여서 가를 만들자.')
unit(5,'hangul','마와 모','compose',['h29','h26'],parts=['ㅁ','ㅗ'],target='모',options=['ㅁ','ㅏ','ㅗ'],prompt='미음에 오를 붙이면 모!')
unit(5,'hangul','나비 이름표','compose',['butterfly','tree'],parts=['나','비'],target='나비',options=['비','나','무'],prompt='나와 비를 차례로 붙여 볼까?')
unit(5,'hangul','간판 읽기','match',['h43','h45'],target='사과',options=['바다','사과'],prompt='사과 간판을 찾아볼까?',hide_picture=True)
unit(2,'numbers','하나','count',['strawberry'],target=1,start=0,prompt='딸기 하나를 접시에 놓아 볼까?')
unit(2,'numbers','하나, 둘','count',['strawberry'],target=2,start=0,prompt='딸기를 하나씩 놓아 보자.')
unit(2,'numbers','한 자리에 하나','count',['sock'],target=2,start=0,prompt='두 자리에 양말을 하나씩 놓자.',slots=True)
unit(3,'numbers','둘과 셋','count',['apple'],target=3,start=0,prompt='하나씩 놓고 모두 몇 개인지 보자.')
unit(3,'numbers','하나씩 나누기','count',['carrot'],target=3,start=0,prompt='세 자리에 당근을 하나씩 놓자.',slots=True)
unit(3,'numbers','점 주문표','count',['pear'],target=2,start=0,prompt='점만큼 배를 담아 볼까?')
unit(4,'numbers','수 카드 1에서 5','quantity',['apple'],target=3,options=[2,3,4],prompt='사과를 세고 숫자를 붙여 볼까?')
unit(4,'numbers','어느 쪽이 많지?','compare',['apple'],target=3,options=[2,3],prompt='한 개씩 짝지어 보고 많은 쪽을 골라 볼까?')
unit(4,'numbers','수 줄 빈칸','match',['n1','n2','n3'],target='3',options=['2','3','4'],prompt='일, 이, 다음 숫자는?',sequence=['1','2','?'])
unit(5,'numbers','여섯에서 열','quantity',['apple'],target=7,options=[6,7,8],prompt='다섯 개와 두 개! 모두 몇 개일까?')
unit(5,'numbers','한 개 더, 한 개 덜','count',['cookie'],target=4,start=5,prompt='쿠키 네 개를 준비해 줄래?',submit=True)
unit(5,'numbers','열 묶음과 낱개','count',['apple'],target=12,start=10,prompt='열 개 묶음에 두 개를 더 놓아 볼까?',submit=True)
unit(2,'english','공, ball','explore',['eB'],prompt='공이다! 영어 이름도 들어 볼까?')
unit(2,'english','강아지, dog','explore',['eD'],prompt='강아지네! 쓰다듬어 볼까?')
unit(2,'english','사과, apple','explore',['eA'],prompt='사과다! 영어 이름도 들어 보자.')
unit(3,'english','ball과 dog','choose',['eB','eD'],target='eB',prompt='영어 이름을 듣고 공을 찾아볼까?')
unit(3,'english','apple과 banana','choose',['eA','banana'],target='eA',prompt='영어 이름을 잘 들어봐.')
unit(3,'english','cat과 dog','choose',['eC','eD'],target='eD',prompt='강아지의 영어 이름을 들어 볼까?')
unit(4,'english','A와 apple','match',['eA'],target='A',options=['A','B'],prompt='사과 이름 앞에 A가 있네!')
unit(4,'english','B와 ball','match',['eB'],target='B',options=['A','B'],prompt='공 이름 앞의 B를 찾아보자.')
unit(4,'english','대문자와 소문자','match',['eA'],target='a',options=['a','b'],prompt='A와 a! 같은 글자의 두 모양이야.',symbol='A')
unit(5,'english','대소문자 편지','match',['eD'],target='d',options=['c','d'],prompt='D의 짝 소문자 d를 찾아볼까?',symbol='D')
unit(5,'english','첫소리 우체국','match',['eB','banana'],target='B',options=['B','D'],prompt='Ball, banana. 같은 첫소리의 B를 찾아보자.')
unit(5,'english','사과 두 개 주세요','count',['eA'],target=2,start=0,prompt='사과 두 개 주문을 들어 보자.',order_voice=voice('Two apples, please.','en'),submit=True)
unit(2,'shop','사과 그림 카드','explore',['apple'],prompt='사과 그림이랑 사과가 만났네!')
unit(2,'shop','배 한 개','count',['pear'],target=1,start=0,prompt='배 한 개를 바구니에 담자.')
unit(2,'shop','바나나 이름표','explore',['banana'],prompt='바나나를 꺼내서 이름표에 놓아 볼까?')
unit(3,'shop','사과와 배 주문','choose',['apple','pear'],target='pear',prompt='배를 골라서 건네줄래?')
unit(3,'shop','과일 둘','count',['apple'],target=2,start=0,prompt='점 두 개만큼 과일을 담자.')
unit(3,'shop','같은 과일끼리','sort',['apple','pear','apple'],options=['apple','pear'],prompt='사과와 배를 같은 그림 상자에 놓아 보자.')
unit(4,'shop','배 이름표','match',['pear'],target='배',options=['배','사과'],prompt='배에 이름표를 붙이자.')
unit(4,'shop','수량 주문','count',['pear'],target=2,start=0,prompt='숫자 2만큼 배를 담아 볼까?',submit=True)
unit(4,'shop','번갈아 진열','pattern',['apple','pear'],sequence=['apple','pear','apple','pear'],target='apple',options=['apple','pear'],prompt='사과, 배. 다음 과일은?')
unit(5,'shop','낱말 주문표','match',['apple'],target='사과',options=['배','사과'],prompt='사과 주문 이름표를 찾아보자.',hide_picture=True)
unit(5,'shop','도시락을 고쳐요','count',['pear'],target=2,start=3,prompt='배 두 개를 준비해 줄래?',submit=True)
unit(5,'shop','두 손님 주문','orders',['apple','pear'],targets=[2,3],prompt='두 바구니에 주문한 만큼 담아 보자.')
unit(2,'bakery','빵 이름 카드','explore',['bread'],prompt='빵이다! 이름 카드를 톡!')
unit(2,'bakery','쿠키 하나','count',['cookie'],target=1,start=0,prompt='쿠키 하나를 접시에 놓자.')
unit(2,'bakery','접시마다 하나','count',['cookie'],target=2,start=0,prompt='두 접시에 쿠키를 하나씩 놓자.',slots=True)
unit(3,'bakery','빵과 쿠키','choose',['bread','cookie'],target='cookie',prompt='쿠키를 골라 줄래?')
unit(3,'bakery','쿠키 둘','count',['cookie'],target=2,start=0,prompt='접시에 쿠키 두 개를 놓자.')
unit(3,'bakery','동그라미와 별','choose',['cookie','star'],target='star',prompt='별 모양을 찾아볼까?')
unit(4,'bakery','모양 메뉴','sort',['star','cookie','star'],options=['cookie','star'],prompt='같은 모양 메뉴에 쿠키를 놓자.')
unit(4,'bakery','숫자 집게','quantity',['bread'],target=4,options=[3,4,5],prompt='빵을 세고 숫자 집게를 붙여 볼까?')
unit(4,'bakery','쿠키 줄','pattern',['star','cookie'],sequence=['star','cookie','star','cookie'],target='star',options=['star','cookie'],prompt='별, 동그라미. 다음 쿠키를 찍어 보자.')
unit(5,'bakery','봉투 이름표','match',['cookie'],target='쿠키',options=['빵','쿠키'],prompt='쿠키 봉투에 이름표를 붙이자.')
unit(5,'bakery','쿠키 나누기','orders',['cookie','cookie'],targets=[2,3],prompt='두 손님에게 쿠키를 나눠 볼까?')
unit(5,'bakery','묶음 무늬 이어가기','pattern',['star','cookie'],sequence=['star','star','cookie','star','star','cookie'],target='star',options=['star','cookie'],prompt='별, 별, 동그라미. 다음 묶음은?')
cards={'hangul':[k for k in items if k.startswith('h') and k[1:].isdigit()],
       'english':['e'+x[0] for x in english], 'numbers':['n'+str(n) for n in range(21)]}
# Copy original centre line paths into engine-independent JSON.
base=source.split('final tracePaths')[1].split('final learningItems')[0]
paths={}
for key,body in re.findall(r"'([^']+)': \[(.*?)\n  \],",base,re.S):
    strokes=[]
    for raw in re.findall(r'stroke\(\[(.*?)\],?\s*\)',body,re.S):
        points=re.findall(r'\[([\d.,\s]+)\]',raw)
        if points: strokes.append([[float(v) for v in p.split(',') if v.strip()] for p in points])
    if strokes: paths[key]=strokes
extra=old('lib/features/tracing/data/additional_paths.dart').split('...base,',1)[1].split('final curves')[0]
extra=re.sub(r'//[^\n]*','',extra)
for key,body in re.findall(r"'([^']+)': \[(.*?)\],\s*(?='|\};)",extra,re.S):
    strokes=[]
    for m in re.finditer(r'_line\(\[([^]]*)\]\)|_oval\(([^)]*)\)',body,re.S):
        if m[1]:
            nums=[float(x) for x in m[1].split(',') if x.strip()]
            strokes.append([nums[i:i+2] for i in range(0,len(nums),2)])
        else:
            parts=m[2].split(',')
            x,y,rx,ry=[float(v) for v in parts[:4]]
            start=-math.pi/2; sweep=-2*math.pi
            for part in parts[4:]:
                if ':' in part:
                    name,value=part.split(':',1)
                    number=eval(value, {'__builtins__':{}}, {'math':math})
                    if name.strip()=='start': start=number
                    if name.strip()=='sweep': sweep=number
            strokes.append([[x+rx*math.cos(start+sweep*i/48),y+ry*math.sin(start+sweep*i/48)] for i in range(49)])
    if strokes: paths[key]=strokes
def fit(g,x,y,w,h): return [[[x+a*w,y+b*h] for a,b in s] for s in paths[g]]
for sy,c in zip('가나다라마바사아자차카타파하','ㄱㄴㄷㄹㅁㅂㅅㅇㅈㅊㅋㅌㅍㅎ'):
    paths[sy]=fit(c,0,.05,.52,.9)+fit('ㅏ',.48,.05,.52,.9)
paths['모']=fit('ㅁ',.05,0,.9,.54)+fit('ㅗ',.05,.46,.9,.54)
paths['무']=fit('ㅁ',.05,0,.9,.54)+fit('ㅜ',.05,.46,.9,.54)
paths['기']=fit('ㄱ',0,.05,.52,.9)+fit('ㅣ',.48,.05,.52,.9)
paths['비']=fit('ㅂ',0,.05,.52,.9)+fit('ㅣ',.48,.05,.52,.9)
paths['과']=fit('ㄱ',0,0,.55,.55)+fit('ㅗ',0,.45,.55,.55)+fit('ㅏ',.5,.05,.5,.9)
for n in range(10,21):
    paths[str(n)]=fit(str(n)[0],0,0,.48,1)+fit(str(n)[1],.52,0,.48,1)
for word in ['사과','나무','바다','사자','하마','나비','아기']:
    paths[word]=fit(word[0],0,0,.48,1)+fit(word[1],.52,0,.48,1)
paths['—']=[[[.2,.5],[.8,.5]]]; paths['│']=[[[.5,.2],[.5,.8]]]
paths['◯']=[[[.5+.3*math.cos(i*math.tau/48),.5+.3*math.sin(i*math.tau/48)] for i in range(49)]]
paths['⌒']=[[[.15+i*.7/48,.5-.18*math.sin(i*math.pi*2/48)] for i in range(49)]]
paths['dot']=[[[.49,.5],[.51,.5]]]
paths['zigzag']=[[[.18,.7],[.39,.3],[.61,.7],[.82,.3]]]
for n,(s,_,_,_) in enumerate(hangul): assert s in paths,s
for l,_,_ in english: assert l in paths and l.lower() in paths,l
for n in range(21): assert str(n) in paths,n
counts=['하나','둘','셋','넷','다섯','여섯','일곱','여덟','아홉','열','열하나','열둘','열셋','열넷','열다섯','열여섯','열일곱','열여덟','열아홉','스물']
shared={x:voice(x) for x in ['다시 해 볼까?','하나가 더 있네.','조금 더 놓아 볼까?','같은 그림을 찾아보자.','잘 봐. 같이 해 보자.','모두 두 개!','한 번 더 해 볼까?']+counts}
out=dict(routes=routes,items=items,cards=cards,shared=shared,voices=voices)
(ROOT/'godot/workbook.json').write_text(json.dumps(out,ensure_ascii=False,indent=2))
(ROOT/'godot/workbook_paths.json').write_text(json.dumps(paths,ensure_ascii=False))
print('units',sum(map(len,routes.values())),'cards',len(items),'paths',len(paths),'voices',len(voices))
