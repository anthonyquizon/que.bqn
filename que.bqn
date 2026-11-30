⟨F,code⟩←•Import "lib.bqn"
⟨rs,shade,red,blue,grey,Gradient⟩←code
e←@+27 ⋄ fr←1÷30 ⋄ nl←@+10                                        # fr: frames per second
# BQN primitive glyphs: functions, 1-modifiers, 2-modifiers
gl←⟨
  "+-×÷⋆√⌊⌈|¬∧∨<>≠=≤≥≡≢⊣⊢⥊∾≍⋈↑↓↕«»⌽⍉/⍋⍒⊏⊑⊐⊒∊⍷⊔!"
  "˙˜˘¨⌜⁼´˝`"
  "∘○⊸⟜⌾⊘◶⎉⚇⍟⎊"
⟩

# max 
Repr←{𝕊: ⋈𝕩⊑shade }

Fmt‿· ← F ⟨
  •Type
  •Decompose
  gl
  Repr                        # Format number
⟩

Out←{
  n←1-˜≠shade
  •Out Fmt ⌊0.5+n×𝕩÷(⌈´-⌊´)⥊𝕩
}

⟨Range⟩←•MakeRand 0
z←2‿2‿3‿9⥊10 Range 100
•SHOW z
Out z
#•Out rs



Input⇐{
   𝕊@:𝕊•term.CharN@
;  𝕊𝕩:𝕩=e?𝕩∾e𝕊•term.CharN@
;  𝕊𝕩:𝕩<@+128?⟨𝕩⟩
;  𝕊𝕩:𝕩<@+224?•FromUTF8𝕩∾⟨•term.CharN@⟩
;  𝕊𝕩:𝕩<@+240?•FromUTF8𝕩∾⟨•term.CharN@,•term.CharN@⟩
;  𝕊𝕩:        •FromUTF8𝕩∾⟨•term.CharN@,•term.CharN@,•term.CharN@⟩
; e𝕊0:@
; e𝕊𝕩:⊑𝕩∊∾'~'∾+⟜(↕26)¨"Aa"?𝕩
; e𝕊𝕩:𝕩⋄𝕩∾e𝕊•term.CharN@
}
