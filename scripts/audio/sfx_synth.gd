class_name SfxSynth
extends Node
## Sintetizador procedural de efectos de sonido retro-industriales (sin archivos externos).

const SAMPLE_RATE: int = 22050
static var _cache: Dictionary = {}

static func get_stream(sound_name: String) -> AudioStreamWAV:
	if _cache.has(sound_name):
		return _cache[sound_name] as AudioStreamWAV

	var wav: AudioStreamWAV = _synthesize(sound_name)
	_cache[sound_name] = wav
	return wav

static func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false

	var n: int = samples.size()
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(n * 2)
	for i in range(n):
		var v: int = clampi(int(round(samples[i] * 32767.0)), -32768, 32767)
		bytes.encode_s16(i * 2, v)
	wav.data = bytes
	return wav

static func _noise(seed_val: int) -> float:
	var x: int = (seed_val * 1103515245 + 12345) & 0x7fffffff
	return (float(x) / 1073741823.5) - 1.0

static func _synthesize(sound_name: String) -> AudioStreamWAV:
	var dur: float = 0.25
	match sound_name:
		"wrench": dur = 0.18
		"welder": dur = 0.42
		"brush": dur = 0.26
		"scan": dur = 0.34
		"hammer": dur = 0.36
		"melee_swing": dur = 0.20
		"melee_hit": dur = 0.24
		"rivet_shot": dur = 0.17
		"shotgun": dur = 0.34
		"crossbow": dur = 0.28
		"plasma_cannon": dur = 0.56
		"reload": dur = 0.28
		"zombie_hit": dur = 0.16
		"zombie_die": dur = 0.42
		"player_hurt": dur = 0.28
		"pickup": dur = 0.22
		"coin": dur = 0.32
		"discount_chime": dur = 0.58
		"fine_buzzer": dur = 0.46
		"overclock_ok": dur = 0.62
		"overclock_fail": dur = 0.58
		"barricade_hit": dur = 0.24
		"eclipse_horn": dur = 1.45
		"dawn_bell": dur = 1.30
		"ui_click": dur = 0.065
		"camera_toggle": dur = 0.14
		"scanner_beep": dur = 0.15
		"scanner_sweep": dur = 0.48
		"tell_found": dur = 0.42
		"tell_fake": dur = 0.44
		"seal_stamp": dur = 0.34
		"auction_gavel": dur = 0.42
		"weapon_jam": dur = 0.24
		"level_clear": dur = 1.15
		"report_guard": dur = 0.56
		"deal_sign": dur = 0.26
		"map_select": dur = 0.11
		_: dur = 0.12

	var count: int = maxi(16, int(dur * float(SAMPLE_RATE)))
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(count)

	var phase: float = 0.0
	var phase2: float = 0.0
	var lp: float = 0.0

	for i in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var u: float = t / dur
		var s: float = 0.0
		var nz: float = _noise(i + sound_name.hash())

		match sound_name:
			"wrench":
				# Clic metálico de trinquete + ping de latón
				var f: float = 920.0 if u < 0.35 else 1380.0
				phase += TAU * f / SAMPLE_RATE
				var env: float = exp(-fmod(u, 0.35) * 28.0) * (1.0 - u)
				s = (sin(phase) * 0.55 + nz * 0.25) * env * 0.72

			"welder":
				# Siseo eléctrico + chisporroteo filtrado
				lp = lerpf(lp, nz, 0.38)
				var crackle: float = 0.5 + 0.5 * sin(TAU * 42.0 * t + nz * 1.4)
				var env: float = sin(PI * clampf(u, 0.0, 1.0)) * 0.9
				s = ((nz - lp) * 0.65 * crackle + sin(TAU * 180.0 * t) * 0.14) * env * 0.55

			"brush":
				# Raspado de cerdas de bronce sobre metal
				lp = lerpf(lp, nz, 0.48)
				var sweep: float = sin(PI * u) * (0.65 + 0.35 * sin(TAU * 14.0 * t))
				s = (nz - lp * 0.6) * sweep * 0.42

			"scan":
				# Barrido de sonar alquímico ascendente
				var f: float = lerpf(420.0, 1520.0, u)
				phase += TAU * f / SAMPLE_RATE
				var ping: float = sin(phase) + 0.35 * sin(phase * 2.0)
				var env: float = (1.0 - u) * (0.65 + 0.35 * sin(TAU * 18.0 * t))
				s = ping * env * 0.42

			"hammer":
				# Impacto resonante de yunque (latón + armónicos inarmónicos)
				var env_body: float = exp(-t * 10.5)
				var env_hit: float = exp(-t * 48.0)
				s = (
					sin(TAU * 540.0 * t) * 0.42 +
					sin(TAU * 1190.0 * t) * 0.28 +
					sin(TAU * 1930.0 * t) * 0.16
				) * env_body + nz * env_hit * 0.45
				s *= 0.65

			"melee_swing":
				# Silbido de aire con ruido paso-bajo
				var cutoff: float = lerpf(0.08, 0.42, sin(PI * u))
				lp = lerpf(lp, nz, cutoff)
				s = lp * sin(PI * u) * 0.85

			"melee_hit":
				# Golpe contundente seco + chasquido metálico
				var f: float = lerpf(210.0, 58.0, u)
				phase += TAU * f / SAMPLE_RATE
				s = (sin(phase) * exp(-t * 16.0) * 0.72 + nz * exp(-t * 36.0) * 0.48)

			"rivet_shot":
				# Remachadora neumática rápida
				var f: float = lerpf(620.0, 110.0, clampf(u * 1.4, 0.0, 1.0))
				phase += TAU * f / SAMPLE_RATE
				s = (sin(phase) * exp(-t * 24.0) * 0.65 + nz * exp(-t * 38.0) * 0.55) * 0.85

			"shotgun":
				# Estruendo ancho de metralla
				var f: float = lerpf(185.0, 42.0, clampf(u * 1.1, 0.0, 1.0))
				phase += TAU * f / SAMPLE_RATE
				lp = lerpf(lp, nz, 0.55)
				s = (sin(phase) * 0.7 + lp * 0.85) * exp(-t * 9.5) * 0.90

			"crossbow":
				# Cuerda tensa + zumbido rúnico cian
				var f: float = lerpf(780.0, 290.0, u)
				phase += TAU * f / SAMPLE_RATE
				phase2 += TAU * (f * 1.5) / SAMPLE_RATE
				s = (sin(phase) * 0.5 + sin(phase2) * 0.25 + nz * exp(-t * 45.0) * 0.35) * exp(-t * 11.0) * 0.78

			"plasma_cannon":
				# Explosión grave de fósforo con reverberación sintética
				var f: float = lerpf(260.0, 38.0, pow(u, 0.55))
				phase += TAU * f / SAMPLE_RATE
				phase2 += TAU * (f * 2.02) / SAMPLE_RATE
				lp = lerpf(lp, nz, 0.28)
				var env: float = exp(-t * 5.2)
				s = (tanh(sin(phase) * 1.8) * 0.62 + sin(phase2) * 0.2 + lp * 0.62) * env * 0.85

			"reload":
				# Doble clic mecánico de recámara
				var e1: float = exp(-maxf(0.0, t - 0.0) * 45.0) if t < 0.12 else 0.0
				var e2: float = exp(-maxf(0.0, t - 0.13) * 40.0) if t >= 0.13 else 0.0
				var f1: float = 680.0 if t < 0.12 else 1040.0
				phase += TAU * f1 / SAMPLE_RATE
				s = (sin(phase) * 0.45 + nz * 0.35) * (e1 + e2) * 0.7

			"zombie_hit":
				# Impacto viscoso + crunch
				var f: float = lerpf(290.0, 95.0, u)
				phase += TAU * f / SAMPLE_RATE
				s = (sin(phase) * 0.5 + nz * 0.45) * exp(-t * 20.0) * 0.72

			"zombie_die":
				# Descenso grotesco ácido + disipación
				var f: float = lerpf(260.0, 52.0, u) + sin(TAU * 16.0 * t) * 28.0
				phase += TAU * f / SAMPLE_RATE
				lp = lerpf(lp, nz, 0.22)
				s = (tanh(sin(phase) * 1.4) * 0.5 + lp * 0.35) * (1.0 - u) * 0.68

			"player_hurt":
				# Golpe sordo + vibración de peligro
				var f: float = lerpf(150.0, 62.0, u)
				phase += TAU * f / SAMPLE_RATE
				s = (sin(phase) * 0.75 + nz * 0.3) * exp(-t * 11.0) * 0.85

			"pickup":
				# Dos notas rápidas alegres
				var f: float = 660.0 if u < 0.45 else 990.0
				phase += TAU * f / SAMPLE_RATE
				s = sin(phase) * exp(-fmod(u, 0.45) * 12.0) * (1.0 - u * 0.5) * 0.48

			"coin":
				# Tintineo doble de oro
				var f: float = 1175.0 if u < 0.32 else 1568.0
				phase += TAU * f / SAMPLE_RATE
				s = (sin(phase) * 0.65 + sin(phase * 2.0) * 0.25) * exp(-t * 8.5) * 0.52

			"discount_chime":
				# Arpegio luminoso de 3 notas (10% descuento!)
				var f: float = 523.25
				if u >= 0.62:
					f = 783.99
				elif u >= 0.30:
					f = 659.25
				phase += TAU * f / SAMPLE_RATE
				s = (sin(phase) * 0.62 + sin(phase * 2.0) * 0.22) * (1.0 - u * 0.75) * 0.52

			"fine_buzzer":
				# Zumbador grave de multa
				var f: float = 155.0 if u < 0.48 else 128.0
				phase += TAU * f / SAMPLE_RATE
				var sq: float = 1.0 if sin(phase) >= 0.0 else -1.0
				s = (sq * 0.36 + sin(phase * 0.5) * 0.25) * (1.0 - u * 0.55) * 0.55

			"overclock_ok":
				# Acorde brillante ascendente de latón/rúnico
				var f1: float = 440.0 if u < 0.35 else 554.37
				var f2: float = 659.25 if u < 0.35 else 880.0
				phase += TAU * f1 / SAMPLE_RATE
				phase2 += TAU * f2 / SAMPLE_RATE
				s = (sin(phase) * 0.45 + sin(phase2) * 0.38) * exp(-maxf(0.0, t - 0.1) * 4.5) * 0.6

			"overclock_fail":
				# Estallido de vapor y descenso metálico
				var f: float = lerpf(320.0, 72.0, u)
				phase += TAU * f / SAMPLE_RATE
				lp = lerpf(lp, nz, 0.35)
				s = (tanh(sin(phase) * 1.6) * 0.45 + lp * 0.55) * exp(-t * 4.2) * 0.72

			"barricade_hit":
				# Golpe sobre madera gruesa
				var f: float = lerpf(170.0, 54.0, u)
				phase += TAU * f / SAMPLE_RATE
				s = (sin(phase) * 0.65 + nz * exp(-t * 32.0) * 0.45) * exp(-t * 14.0) * 0.8

			"eclipse_horn":
				# Cuerno grave industrial anunciando la noche del Eclipse
				var attack: float = clampf(u * 6.0, 0.0, 1.0)
				var decay: float = clampf((1.0 - u) * 2.2, 0.0, 1.0)
				var f: float = 73.42 + sin(TAU * 1.4 * t) * 1.5 # Re grave
				phase += TAU * f / SAMPLE_RATE
				phase2 += TAU * (f * 1.498) / SAMPLE_RATE # quinta lúgubre
				var wave: float = sin(phase) * 0.55 + sin(phase * 2.0) * 0.25 + sin(phase2) * 0.28 + sin(phase * 3.0) * 0.12
				s = tanh(wave * 1.4) * attack * decay * 0.78

			"dawn_bell":
				# Campana cálida de bronce anunciando el amanecer
				var env: float = exp(-t * 2.6)
				s = (
					sin(TAU * 523.25 * t) * 0.52 +
					sin(TAU * 1046.5 * t) * 0.24 +
					sin(TAU * 1567.98 * t) * 0.16 +
					sin(TAU * 2093.0 * t) * 0.08
				) * env * 0.62

			"ui_click":
				var f: float = 980.0
				phase += TAU * f / SAMPLE_RATE
				s = sin(phase) * exp(-t * 65.0) * 0.42

			"camera_toggle":
				var f: float = lerpf(420.0, 760.0, u)
				phase += TAU * f / SAMPLE_RATE
				s = (sin(phase) * 0.5 + nz * 0.15) * exp(-t * 26.0) * 0.45

			"scanner_beep":
				var f: float = 1240.0 if u < 0.5 else 1560.0
				phase += TAU * f / SAMPLE_RATE
				s = (sin(phase) * 0.6 + sin(phase * 2.0) * 0.18) * exp(-fmod(u, 0.5) * 14.0) * 0.45

			"scanner_sweep":
				var f: float = lerpf(320.0, 1480.0, sin(PI * u))
				phase += TAU * f / SAMPLE_RATE
				s = (sin(phase) * 0.45 + sin(phase * 0.5) * 0.22 + nz * 0.08) * sin(PI * u) * 0.48

			"tell_found":
				var f: float = 587.33 if u < 0.45 else 880.0
				phase += TAU * f / SAMPLE_RATE
				phase2 += TAU * (f * 1.25) / SAMPLE_RATE
				s = (sin(phase) * 0.48 + sin(phase2) * 0.34) * exp(-fmod(u, 0.45) * 6.5) * (1.0 - u * 0.4) * 0.58

			"tell_fake":
				var f: float = 220.0 if u < 0.45 else 185.0
				phase += TAU * f / SAMPLE_RATE
				phase2 += TAU * (f * 1.414) / SAMPLE_RATE # tritono sospechoso
				s = (tanh((sin(phase) + sin(phase2)) * 1.2) * 0.45 + nz * 0.18) * (1.0 - u * 0.65) * 0.55

			"seal_stamp":
				# Golpe firme de sello de lacre/latón + timbre metálico
				var thud: float = sin(TAU * lerpf(185.0, 62.0, minf(1.0, u * 3.0)) * t) * exp(-t * 24.0)
				var ping: float = sin(TAU * 1320.0 * t) * exp(-maxf(0.0, t - 0.03) * 11.0)
				s = (thud * 0.72 + nz * exp(-t * 40.0) * 0.38 + ping * 0.35) * 0.75

			"auction_gavel":
				# Doble golpe de martillo de madera de subasta
				var e1: float = exp(-t * 36.0) if t < 0.18 else 0.0
				var e2: float = exp(-(t - 0.19) * 30.0) if t >= 0.19 else 0.0
				var f: float = 240.0 if t < 0.18 else 205.0
				phase += TAU * f / SAMPLE_RATE
				s = (sin(phase) * 0.75 + sin(phase * 2.15) * 0.28 + nz * 0.45) * (e1 + e2) * 0.85

			"weapon_jam":
				# Encasquillado mecánico seco y áspero
				var e1: float = exp(-t * 42.0) if t < 0.10 else 0.0
				var e2: float = exp(-(t - 0.105) * 36.0) if t >= 0.105 else 0.0
				var f: float = 340.0 if t < 0.10 else 190.0
				phase += TAU * f / SAMPLE_RATE
				s = (sin(phase) * 0.45 + nz * 0.65) * (e1 + e2) * 0.78

			"level_clear":
				# Fanfarria triunfal de 4 notas (Do-Mi-Sol-Do)
				var f: float = 523.25
				if u >= 0.68:
					f = 1046.50
				elif u >= 0.44:
					f = 783.99
				elif u >= 0.22:
					f = 659.25
				phase += TAU * f / SAMPLE_RATE
				phase2 += TAU * (f * 0.5) / SAMPLE_RATE
				var env: float = exp(-maxf(0.0, u - 0.68) * 3.8) if u >= 0.68 else 0.92
				s = (sin(phase) * 0.46 + sin(phase * 2.0) * 0.18 + sin(phase2) * 0.28) * env * 0.62

			"report_guard":
				# Silbato breve y alerta de la Guardia
				var f: float = 1680.0 + sin(TAU * 22.0 * t) * 90.0
				if u > 0.52:
					f = 1980.0 + sin(TAU * 18.0 * t) * 70.0
				phase += TAU * f / SAMPLE_RATE
				var gate: float = 0.0 if (u > 0.44 and u < 0.52) else 1.0
				s = (sin(phase) * 0.62 + nz * 0.08) * gate * (1.0 - u * 0.5) * 0.48

			"deal_sign":
				# Rasgo de pluma y moneda de cierre
				lp = lerpf(lp, nz, 0.42)
				var quill: float = (nz - lp * 0.5) * (1.0 - u) * 0.42 if u < 0.55 else 0.0
				var chime: float = sin(TAU * 1046.5 * t) * exp(-maxf(0.0, t - 0.12) * 14.0) * 0.48 if u >= 0.46 else 0.0
				s = quill + chime

			"map_select":
				var f: float = lerpf(560.0, 880.0, u)
				phase += TAU * f / SAMPLE_RATE
				s = (sin(phase) * 0.55 + nz * 0.16) * exp(-t * 38.0) * 0.52

			_:
				phase += TAU * 520.0 / SAMPLE_RATE
				s = sin(phase) * exp(-t * 32.0) * 0.35

		buf[i] = clampf(s, -0.98, 0.98)

	return _make_wav(buf)
