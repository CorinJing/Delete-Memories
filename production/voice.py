from pathlib import Path
import subprocess as sp, tempfile, wave
base=Path(__file__).resolve().parent.parent/'audio'
lines=[
('bridge','下一站，白鹭桥。',166),('demo','下一站，小满。请带好您的随身物品。',169),
('ask','您同意把今天的练习，发给康复师吗？',165),('yes','同意。',108),
('license','那我们用您的声音，以后替您报新站，可以吗？',161),
('try','下，下一，',100),('next','下一站。',102),('name','小满。',92),
('take','带好你的，',104),('bag','小书包。',92),('safe','车辆起步，请坐稳扶好。',164)]
with tempfile.TemporaryDirectory() as d:
 for key,words,rate in lines:
    name={'ask':'Eddy (中文（中国大陆）)','license':'Eddy (中文（中国大陆）)'}.get(key,'Tingting')
    tmp=d+'/'+key+'.aiff'
    sp.run(['say','-v',name,'-r',str(rate),'-o',tmp,words],check=True)
    file=base/(key+'.wav')
    sp.run(['afconvert','-f','WAVE','-d','LEI16@22050',tmp,str(file)],check=True)
    with wave.open(str(file)) as f:
        print(key,round(f.getnframes()/f.getframerate(),2))
        assert f.getnframes()>1000
