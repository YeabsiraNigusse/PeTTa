; run with
;
;     .../PeTTa$ sh run.sh ../plnAttentionFused/entryB.metta 




!(import! &self (library lib_import))

!(git-import! "https://github.com/iCog-Labs-Dev/metta-attention.git")

!(import! &self (library metta-attention lib))



; manual testing
;!(getAttentionParam FUNDS_STI)








(= (kb)
   ((Sentence ((Inheritance Sam
                            Raven)
               (stv 0.99 0.9)) (1))
    
    (Sentence ((Inheritance Pingu
                            Penguin)
               (stv 0.99 0.9)) (2))
    
    (Sentence ((Implication (Inheritance $1
                                         Penguin)
                            (Not (Inheritance $1
                                              (IntSet flies))))
               (stv 1.0 0.9)) (3))

    (Sentence ((Inheritance Raven
                            Bird)
               (stv 0.99 0.9)) (4))
    
    (Sentence ((Inheritance Penguin
                            Bird)
               (stv 0.99 0.9)) (5))

    (Sentence ((Inheritance Bird
                            (IntSet flies))
               (stv 0.99 0.9)) (6))))










; setup: create MeTTa-space
!(bind! &incidentB (new-space))



; helper to convert actual belief to attention-link
(= (to-attention-link (Sentence ((Inheritance $L $R) $TV) $Stamp))
   (SimilarityLink $L $R))

; converts from beliefs to attention links
(= (get-attention-links $list)
   (collapse (to-attention-link (superpose $list))))


; manual testing
;!(get-attention-links (kb))







;; Helper to generate the entry for both the left and right side
(= (incident-entry (SimilarityLink $L $R))
   (superpose (
      ($L ((SimilarityLink $L $R)))
      ($R ((SimilarityLink $L $R)))
   ))
)


; manual testing
!(collapse (incident-entry (superpose (get-attention-links (kb)))))

;; Populate &incidentB for all attention links
;!(add-atom &incidentB (incident-entry (superpose (get-attention-links (kb)))))






(= (sentence->incident-entries $sentence)
   (let (Sentence ((Inheritance $L $R) $tv) $stamp) $sentence
        (superpose (
           ($L ((SimilarityLink $L $R)))
           ($R ((SimilarityLink $L $R)))
        ))))


!(collapse (sentence->incident-entries (superpose (kb))))






(= (to-2 (SimilarityLink $L $R))
   ($L (SimilarityLink $L $R)))
(= (to-2 (SimilarityLink $L $R))
   ($R (SimilarityLink $L $R)))

; converts from AttentionLink to tuple of participating atom and attention-link
(= (get-2 $list)
   (collapse (to-2 (superpose $list))))


; manual debugging
!(get-2  (get-attention-links (kb)) )


; (= (add-all-atoms! $space $list)
;    (if (== (size-atom $list) 0)
;        ()
;        (let $head (car-atom $list)
;          (let $tail (cdr-atom $list)
;            (let () (add-atom $space $head)
;              (add-all-atoms! $space $tail))))))

(= (add-all-atoms! $space $list)
   (if (== (size-atom $list) 0)
       ()
       (let $head (car-atom $list)
         (let $tail (cdr-atom $list)
           (let ($atom $link) $head
             (let $_added (add-atom $space ($atom ($link)))
               (add-all-atoms! $space $tail)))))))


!(add-all-atoms! &incidentB    (get-2  (get-attention-links (kb)) ) )


;;; code is copied from  https://github.com/iCog-Labs-Dev/metta-attention/blob/main/attention/test/agents-serial-test.metta



; ================== assertions About inital state of Ecan spaces =============
;!(assertEqual (getAfAtoms) ())
;!(assertEqual (getAllAtomsWithBins) ())





;;; STIMULATE

; TODO : get terms to stimulate from actual questions of PLN reasoning

!(stimulate (SimilarityLink Penguin Raven) 30.0)
!(stimulate Penguin 30.0)
!(stimulate Raven 30.0)









!(getAfAtoms)

;;; RUN AGENTS

!(AFRentCollectionAgent-run)                             ; RentCollectionAgent
!(AFImportanceDiffusionAgent-Run &incidentB (TypeSpace)) ; AFImportanceDiffusionAgent
!(HebbianCreationAgent-Run (TypeSpace))                  ; HebbianCreationAgent
!(HebbianUpdatingAgent-Run (TypeSpace))                  ; HebbianUpdatingAgent



!(getAfAtoms)






;;; RETRIEVE RESULTS


; trivial : is the question
; !(getLti (SimilarityLink Penguin Raven))

; ; is from beliefs
; !(getLti (SimilarityLink Raven Bird))
; !(getLti Raven)
; !(getLti Bird)


