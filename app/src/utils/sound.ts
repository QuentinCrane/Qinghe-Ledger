// Simple sound utility using Web Audio API for better compatibility and no assets dependency
// Base64 encoded short sounds can also be used if needed

class SoundManager {
  private audioContext: AudioContext | null = null
  private enabled: boolean = true

  constructor() {
    try {
      const AudioContextClass = (window.AudioContext || (window as any).webkitAudioContext)
      if (AudioContextClass) {
        this.audioContext = new AudioContextClass()
      }
    } catch (e) {
      console.error('Web Audio API not supported', e)
    }
  }

  setEnabled(enabled: boolean) {
    this.enabled = enabled
  }

  private async ensureContext() {
    if (!this.audioContext) return
    if (this.audioContext.state === 'suspended') {
      await this.audioContext.resume()
    }
  }

  // Apple Pay-like Success Chime (Harmonic)
  async playSuccess() {
    if (!this.enabled) return
    
    try {
      const audio = new Audio('/success.mp3')
      await audio.play()
    } catch (e) {
      console.error('Failed to play success sound:', e)
      // Fallback to oscillator if file fails
      this.playSuccessFallback()
    }
  }

  private async playSuccessFallback() {
    if (!this.enabled || !this.audioContext) return
    await this.ensureContext()

    const now = this.audioContext.currentTime
    
    // Create oscillators for a major chord (C5 - E5 - G5)
    const freqs = [523.25, 659.25, 783.99] 
    
    freqs.forEach((freq, i) => {
      const osc = this.audioContext!.createOscillator()
      const gain = this.audioContext!.createGain()
      
      osc.type = 'sine'
      osc.frequency.value = freq
      
      // Envelope
      gain.gain.setValueAtTime(0, now)
      gain.gain.linearRampToValueAtTime(0.1, now + 0.05)
      gain.gain.exponentialRampToValueAtTime(0.001, now + 0.6)
      
      osc.connect(gain)
      gain.connect(this.audioContext!.destination)
      
      osc.start(now)
      osc.stop(now + 0.6)
    })
  }

  // Simple "Pop" or "Click" for UI feedback
  async playClick() {
    if (!this.enabled || !this.audioContext) return
    await this.ensureContext()

    const now = this.audioContext.currentTime
    const osc = this.audioContext.createOscillator()
    const gain = this.audioContext.createGain()

    osc.type = 'triangle'
    osc.frequency.setValueAtTime(800, now)
    osc.frequency.exponentialRampToValueAtTime(100, now + 0.1)
    
    gain.gain.setValueAtTime(0.05, now)
    gain.gain.exponentialRampToValueAtTime(0.001, now + 0.1)

    osc.connect(gain)
    gain.connect(this.audioContext.destination)

    osc.start(now)
    osc.stop(now + 0.1)
  }

  // Error / Delete sound
  async playDelete() {
    if (!this.enabled || !this.audioContext) return
    await this.ensureContext()

    const now = this.audioContext.currentTime
    const osc = this.audioContext.createOscillator()
    const gain = this.audioContext.createGain()

    osc.type = 'sawtooth'
    osc.frequency.setValueAtTime(150, now)
    osc.frequency.linearRampToValueAtTime(100, now + 0.15)
    
    gain.gain.setValueAtTime(0.05, now)
    gain.gain.linearRampToValueAtTime(0.001, now + 0.15)

    osc.connect(gain)
    gain.connect(this.audioContext.destination)

    osc.start(now)
    osc.stop(now + 0.2)
  }
}

export const soundManager = new SoundManager()
