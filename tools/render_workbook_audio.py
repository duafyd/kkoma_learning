from functools import cache
from pathlib import Path
import json
import re

import numpy as np
from scipy.io.wavfile import write
from helper import load_text_to_speech, load_voice_style

import argparse
parser = argparse.ArgumentParser(description='Render offline workbook audio using Supertonic 3.')
parser.add_argument('model', type=Path, help='Supertonic folder containing model/onnx and model/voice_styles')
args = parser.parse_args()
project = Path(__file__).resolve().parents[1]
root = project / 'godot/sound/lessons'
folder = args.model
lines = json.loads((project / 'godot/workbook.json').read_text())['voices']
engine = load_text_to_speech(str(folder/'model/onnx'))
voice = load_voice_style([str(folder/'model/voice_styles/F1.json')])
np.random.seed(614)
rate = engine.sample_rate

@cache
def render(text, lang):
    if lang == 'ko':
        # Native Korean numeral pronunciations for the numbered writing cards.
        numbers = {'1':'일', '2':'이', '3':'삼', '4':'사', '5':'오'}
        text = re.sub(r'숫자 ([1-5])([을를])', lambda m: '숫자 ' + numbers[m[1]] + ('을' if m[1] in ('1','3') else '를'), text)
    wave, duration = engine(text, lang, voice, 9, .94)
    wave = wave[0, :round(duration[0].item() * rate)]
    points = np.flatnonzero(np.abs(wave) > .008)
    assert points.size, text
    wave = np.pad(wave[max(0, points[0]-int(rate*.04)):min(len(wave), points[-1]+int(rate*.075))], (0, int(rate*.025)))
    wave[:120] *= np.linspace(0, 1, 120)
    wave[-200:] *= np.linspace(1, 0, 200)
    return (wave * (.75 * 32767 / np.max(np.abs(wave)))).astype('int16')


for code, (text, lang) in lines.items():
    out = root / (code + '.wav')
    if not out.exists():
        audio = render(text, lang)
        write(out, rate, audio)
        print(code, round(len(audio)/rate, 2), text, flush=True)
