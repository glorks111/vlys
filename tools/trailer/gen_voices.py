# Fragman seslendirmesi: sherpa-onnx (pip install sherpa-onnx==1.12.40 soundfile) + Piper Türkçe sesleri
# (github.com/k2-fsa/sherpa-onnx/releases/download/tts-models/vits-piper-tr_TR-{fettah,fahrettin,dfki}-medium.tar.bz2).
# Modelleri bu betiğin çalıştığı klasöre açın; çıktı raw_*.wav. Karakter efektleri (perde, yankı, loudnorm) için README’ye bakın.
import sherpa_onnx, soundfile as sf, sys, os
lines = {
 'kurye_1': ('fettah', 'Son teslimat... sonra eve.', 1.0),
 'kasap_1': ('fahrettin', 'Kapıyı kapat, evlat.', 1.05),
 'telsiz_1': ('dfki', 'Acil durum... Şafağa kadar dayanın... Yirmi dalga...', 1.4),
 'asker_1': ('fahrettin', 'Yirmi mi? Kolay.', 0.95),
 'muhendis_1': ('dfki', 'Bunlar enerji. Ne kadar çok, o kadar güçlü.', 0.9),
 'asker_2': ('fahrettin', 'Benim sıram.', 1.0),
 'telsiz_2': ('dfki', 'Sinyali alan herkes... kaç dalga dayandığınızı bildirin.', 0.85),
 'kurye_2': ('fettah', 'Teslimat sürüyor.', 1.0),
}
tts = {}
for k,(v,txt,spd) in lines.items():
  if v not in tts:
    d=os.path.abspath(f'vits-piper-tr_TR-{v}-medium')
    cfg=sherpa_onnx.OfflineTtsConfig(model=sherpa_onnx.OfflineTtsModelConfig(vits=sherpa_onnx.OfflineTtsVitsModelConfig(model=f'{d}/tr_TR-{v}-medium.onnx',tokens=f'{d}/tokens.txt',data_dir=f'{d}/espeak-ng-data'),num_threads=4))
    tts[v]=sherpa_onnx.OfflineTts(cfg)
  a=tts[v].generate(txt,sid=0,speed=spd)
  sf.write(f'raw_{k}.wav',a.samples,a.sample_rate)
  print(k, round(len(a.samples)/a.sample_rate,2))
